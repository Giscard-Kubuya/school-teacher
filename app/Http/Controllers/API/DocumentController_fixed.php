<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Document;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Document Controller for CRUD operations with sync support
 * FIXED to match CourseController pattern exactly
 */
class DocumentController extends Controller
{
    /**
     * Get all documents with filtering
     * GET /api/documents
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');
            $courseId = $request->query('course_id');
            $folderId = $request->query('folder_id');
            $type = $request->query('type');
            $category = $request->query('category');
            $publicationStatus = $request->query('publication_status');
            $search = $request->query('search');

            $query = Document::query();

            // Apply filters
            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            if ($courseId) {
                $query->where('course_id', $courseId);
            }

            if ($folderId) {
                $query->where('folder_id', $folderId);
            }

            if ($type) {
                $query->where('type', $type);
            }

            if ($category) {
                $query->where('category', $category);
            }

            if ($publicationStatus) {
                $query->where('publication_status', $publicationStatus);
            }

            // Search functionality
            if ($search) {
                $query->where(function ($q) use ($search) {
                    $q->where('title', 'like', "%{$search}%")
                      ->orWhere('description', 'like', "%{$search}%")
                      ->orWhere('type', 'like', "%{$search}%")
                      ->orWhere('category', 'like', "%{$search}%");
                });
            }

            $documents = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Documents retrieved', [
                'count' => $documents->count(),
                'filters' => compact('teacherId', 'courseId', 'folderId', 'type', 'category', 'publicationStatus', 'search')
            ]);

            return response()->json([
                'success' => true,
                'data' => $documents->map(fn($document) => $document->toFlutterFormat()),
                'count' => $documents->count(),
                'filters_applied' => array_filter(compact('teacherId', 'courseId', 'folderId', 'type', 'category', 'publicationStatus', 'search')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve documents', [
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve documents',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get documents by teacher ID with filtering (matching course pattern)
     * GET /api/documents/teacher/{teacherId}
     */
    public function byTeacher(string $teacherId, Request $request): JsonResponse
    {
        try {
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Document::where('teacher_id', $teacherId);

            // Apply sync filtering for optimization (matching course pattern)
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            $documents = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Documents retrieved for teacher', [
                'teacher_id' => $teacherId,
                'count' => $documents->count(),
                'filters' => compact('syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $documents->map(fn($document) => $document->toFlutterFormat()),
                'count' => $documents->count(),
                'teacher_id' => $teacherId,
                'filters_applied' => array_filter(compact('syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve documents for teacher', [
                'teacher_id' => $teacherId,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve documents for teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get a specific document by ID
     * GET /api/documents/{id}
     */
    public function show(string $id): JsonResponse
    {
        try {
            $document = Document::find($id);

            if (!$document) {
                return response()->json([
                    'success' => false,
                    'error' => 'Document not found'
                ], 404);
            }

            Log::info('Document retrieved', ['document_id' => $id]);

            return response()->json([
                'success' => true,
                'data' => $document->toFlutterFormat(),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve document', [
                'document_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve document',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create a new document (matching course pattern exactly)
     * POST /api/documents
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'id' => 'required|string|unique:documents,id', // Client-provided ID
                'teacher_id' => 'required|string|exists:teachers,id',
                'course_id' => 'nullable|string|exists:courses,id',
                'folder_id' => 'nullable|string',
                'title' => 'required|string|max:255',
                'description' => 'nullable|string',
                'type' => 'required|in:syllabus,questionnaire,exam,general',
                'category' => 'required|in:syllabus,lecture,assignment,exam,reference,general',
                'file_path' => 'required|string',
                'original_file_name' => 'nullable|string',
                'file_size' => 'required|integer|min:0',
                'mime_type' => 'required|string',
                'is_created_in_app' => 'boolean',
                'access_level' => 'required|in:public,restricted,private,premium',
                'permissions' => 'nullable|array',
                'payment_amount' => 'nullable|numeric|min:0',
                'payment_currency' => 'nullable|string|max:3',
                'publication_status' => 'required|in:draft,published,archived',
                'published_at' => 'nullable|date',
                'required_course_ids' => 'nullable|array',
                'required_document_ids' => 'nullable|array',
                'minimum_grade' => 'nullable|numeric|min:0|max:100',
                'allowed_student_ids' => 'nullable|array',
                'download_count' => 'integer|min:0',
                'view_count' => 'integer|min:0',
                'metadata' => 'nullable|array',  // Accept as array like course
                'questions' => 'nullable|array',  // Accept as array like course
                'allow_student_submissions' => 'nullable|boolean',
                'submission_deadline' => 'nullable|date',
            ]);

            // Set defaults (matching course pattern)
            $validated['is_created_in_app'] = $validated['is_created_in_app'] ?? false;
            $validated['download_count'] = $validated['download_count'] ?? 0;
            $validated['view_count'] = $validated['view_count'] ?? 0;

            // Set sync metadata - data is already synced when it reaches the API (matching course)
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = 1;
            $validated['last_synced_at'] = now();

            $document = Document::create($validated);

            Log::info('Document created', [
                'document_id' => $document->id,
                'title' => $document->title,
                'teacher_id' => $document->teacher_id
            ]);

            return response()->json([
                'success' => true,
                'data' => $document->toFlutterFormat(),
                'message' => 'Document created successfully',
                'timestamp' => now()->toISOString()
            ], 201);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to create document', [
                'error' => $e->getMessage(),
                'input' => $request->except(['file_path'])
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to create document',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Update a document (matching course pattern)
     * PUT /api/documents/{id}
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $document = Document::find($id);

            if (!$document) {
                return response()->json([
                    'success' => false,
                    'error' => 'Document not found'
                ], 404);
            }

            $validated = $request->validate([
                'teacher_id' => 'sometimes|string|exists:teachers,id',
                'course_id' => 'sometimes|nullable|string|exists:courses,id',
                'folder_id' => 'sometimes|nullable|string',
                'title' => 'sometimes|string|max:255',
                'description' => 'sometimes|nullable|string',
                'type' => 'sometimes|in:syllabus,questionnaire,exam,general',
                'category' => 'sometimes|in:syllabus,lecture,assignment,exam,reference,general',
                'file_path' => 'sometimes|string',
                'original_file_name' => 'sometimes|nullable|string',
                'file_size' => 'sometimes|integer|min:0',
                'mime_type' => 'sometimes|string',
                'is_created_in_app' => 'sometimes|boolean',
                'access_level' => 'sometimes|in:public,restricted,private,premium',
                'permissions' => 'sometimes|nullable|array',
                'payment_amount' => 'sometimes|nullable|numeric|min:0',
                'payment_currency' => 'sometimes|nullable|string|max:3',
                'publication_status' => 'sometimes|in:draft,published,archived',
                'published_at' => 'sometimes|nullable|date',
                'required_course_ids' => 'sometimes|nullable|array',
                'required_document_ids' => 'sometimes|nullable|array',
                'minimum_grade' => 'sometimes|nullable|numeric|min:0|max:100',
                'allowed_student_ids' => 'sometimes|nullable|array',
                'download_count' => 'sometimes|integer|min:0',
                'view_count' => 'sometimes|integer|min:0',
                'metadata' => 'sometimes|nullable|array',  // Accept as array like course
                'questions' => 'sometimes|nullable|array',  // Accept as array like course
                'allow_student_submissions' => 'sometimes|nullable|boolean',
                'submission_deadline' => 'sometimes|nullable|date',
            ]);

            // Update sync metadata for immediate sync (matching course pattern)
            $validated['is_dirty'] = 1;
            $validated['sync_status'] = 'pending';
            $validated['sync_version'] = $document->sync_version + 1;
            $validated['last_synced_at'] = now();

            $document->update($validated);

            Log::info('Document updated', [
                'document_id' => $document->id,
                'changes' => array_keys($validated)
            ]);

            return response()->json([
                'success' => true,
                'data' => $document->fresh()->toFlutterFormat(),
                'message' => 'Document updated successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to update document', [
                'document_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to update document',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Soft delete a document (matching course pattern)
     * DELETE /api/documents/{id}
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $document = Document::find($id);

            if (!$document) {
                return response()->json([
                    'success' => false,
                    'error' => 'Document not found'
                ], 404);
            }

            // Soft delete - archive and update sync metadata (matching course pattern)
            $document->update([
                'publication_status' => 'archived',
                'is_dirty' => 1,
                'sync_status' => 'pending',
                'sync_version' => $document->sync_version + 1,
                'last_synced_at' => now()
            ]);

            Log::info('Document soft deleted', ['document_id' => $id]);

            return response()->json([
                'success' => true,
                'message' => 'Document archived successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to delete document', [
                'document_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to delete document',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get documents with sync status information (matching course pattern)
     * GET /api/documents/sync/status
     */
    public function syncStatus(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');

            $query = Document::query();

            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            $documents = $query->orderBy('updated_at', 'desc')->get();

            $syncStats = [
                'total' => $documents->count(),
                'synced' => $documents->where('sync_status', 'synced')->count(),
                'pending' => $documents->where('sync_status', 'pending')->count(),
                'conflict' => $documents->where('sync_status', 'conflict')->count(),
                'error' => $documents->where('sync_status', 'error')->count(),
            ];

            return response()->json([
                'success' => true,
                'data' => $documents->map(function ($document) {
                    return [
                        'id' => $document->id,
                        'title' => $document->title,
                        'type' => $document->type,
                        'category' => $document->category,
                        'sync_status' => $document->sync_status,
                        'is_dirty' => $document->is_dirty,
                        'sync_version' => $document->sync_version,
                        'last_synced_at' => $document->last_synced_at?->toISOString(),
                        'updated_at' => $document->updated_at->toISOString()
                    ];
                }),
                'stats' => $syncStats,
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to get document sync status', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to get document sync status',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Bulk update document sync status (matching course pattern)
     * POST /api/documents/bulk-sync
     */
    public function bulkSync(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'document_ids' => 'required|array',
                'document_ids.*' => 'string|exists:documents,id',
                'operation' => 'required|in:mark_dirty,mark_synced,force_sync'
            ]);

            $documentIds = $validated['document_ids'];
            $operation = $validated['operation'];

            $updated = 0;

            DB::transaction(function () use ($documentIds, $operation, &$updated) {
                foreach ($documentIds as $documentId) {
                    $document = Document::find($documentId);
                    if ($document) {
                        switch ($operation) {
                            case 'mark_dirty':
                                $document->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $document->sync_version + 1,
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'mark_synced':
                                $document->update([
                                    'is_dirty' => 0,
                                    'sync_status' => 'synced',
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'force_sync':
                                $document->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $document->sync_version + 1,
                                    'last_synced_at' => now(),
                                    'conflict_data' => null
                                ]);
                                break;
                        }
                        $updated++;
                    }
                }
            });

            Log::info('Document bulk sync operation completed', [
                'operation' => $operation,
                'document_count' => count($documentIds),
                'updated_count' => $updated
            ]);

            return response()->json([
                'success' => true,
                'message' => "Bulk {$operation} completed",
                'updated_count' => $updated,
                'total_requested' => count($documentIds),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Document bulk sync operation failed', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Bulk sync operation failed',
                'message' => $e->getMessage()
            ], 500);
        }
    }
}