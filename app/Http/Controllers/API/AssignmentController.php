<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Assignment;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Assignment Controller for CRUD operations with sync support
 * Mirrors the DocumentController and CourseController pattern exactly for assignments
 */
class AssignmentController extends Controller
{
    /**
     * Get all assignments with filtering
     * GET /api/assignments
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');
            $courseId = $request->query('course_id');
            $type = $request->query('type');
            $status = $request->query('status');
            $priority = $request->query('priority');
            $search = $request->query('search');
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Assignment::query();

            // Apply filters
            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            if ($courseId) {
                $query->where('course_id', $courseId);
            }

            if ($type) {
                $query->where('type', $type);
            }

            if ($status) {
                $query->where('status', $status);
            }

            if ($priority) {
                $query->where('priority', $priority);
            }

            // Apply sync filtering for optimization
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            // Search functionality
            if ($search) {
                $query->where(function ($q) use ($search) {
                    $q->where('title', 'like', "%{$search}%")
                      ->orWhere('description', 'like', "%{$search}%")
                      ->orWhere('instructions', 'like', "%{$search}%")
                      ->orWhere('course_name', 'like', "%{$search}%");
                });
            }

            $assignments = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Assignments retrieved', [
                'count' => $assignments->count(),
                'filters' => compact('teacherId', 'courseId', 'type', 'status', 'priority', 'search', 'syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $assignments->map(fn($assignment) => $assignment->toFlutterFormat()),
                'count' => $assignments->count(),
                'filters_applied' => array_filter(compact('teacherId', 'courseId', 'type', 'status', 'priority', 'search', 'syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve assignments', [
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve assignments',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get assignments by teacher ID with filtering
     * GET /api/assignments/teacher/{teacherId}
     */
    public function byTeacher(string $teacherId, Request $request): JsonResponse
    {
        try {
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Assignment::where('teacher_id', $teacherId);

            // Apply sync filtering for optimization
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            $assignments = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Assignments retrieved for teacher', [
                'teacher_id' => $teacherId,
                'count' => $assignments->count(),
                'filters' => compact('syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $assignments->map(fn($assignment) => $assignment->toFlutterFormat()),
                'count' => $assignments->count(),
                'teacher_id' => $teacherId,
                'filters_applied' => array_filter(compact('syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve assignments for teacher', [
                'teacher_id' => $teacherId,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve assignments for teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get assignments by course ID with filtering
     * GET /api/assignments/course/{courseId}
     */
    public function byCourse(string $courseId, Request $request): JsonResponse
    {
        try {
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Assignment::where('course_id', $courseId);

            // Apply sync filtering for optimization
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            $assignments = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Assignments retrieved for course', [
                'course_id' => $courseId,
                'count' => $assignments->count(),
                'filters' => compact('syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $assignments->map(fn($assignment) => $assignment->toFlutterFormat()),
                'count' => $assignments->count(),
                'course_id' => $courseId,
                'filters_applied' => array_filter(compact('syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve assignments for course', [
                'course_id' => $courseId,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve assignments for course',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get a specific assignment by ID
     * GET /api/assignments/{id}
     */
    public function show(string $id): JsonResponse
    {
        try {
            $assignment = Assignment::find($id);

            if (!$assignment) {
                return response()->json([
                    'success' => false,
                    'error' => 'Assignment not found'
                ], 404);
            }

            Log::info('Assignment retrieved', ['assignment_id' => $id]);

            return response()->json([
                'success' => true,
                'data' => $assignment->toFlutterFormat(),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve assignment', [
                'assignment_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve assignment',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create a new assignment or update existing one with same ID (for sync)
     * POST /api/assignments
     */
    public function store(Request $request): JsonResponse
    {
        try {
            Log::info('AssignmentController@store called', [
                'request_data' => $request->all(),
                'method' => $request->method(),
                'url' => $request->url()
            ]);

            // First, check if assignment with this ID already exists
            $assignmentId = $request->input('id');
            $existingAssignment = null;

            if ($assignmentId) {
                $existingAssignment = Assignment::find($assignmentId);
            }

            // If assignment exists, check if we should update it instead of creating
            if ($existingAssignment) {
                // If the existing assignment has pending sync status or is dirty,
                // update it instead of throwing validation error
                if ($existingAssignment->sync_status === 'pending' || $existingAssignment->is_dirty) {
                    Log::info('Assignment exists with pending sync, updating instead of creating', [
                        'assignment_id' => $assignmentId,
                        'existing_sync_status' => $existingAssignment->sync_status,
                        'existing_is_dirty' => $existingAssignment->is_dirty
                    ]);

                    return $this->update($request, $assignmentId);
                } else {
                    // Assignment already exists and is synced, mark as synced and return success
                    Log::info('Assignment already exists and is synced', [
                        'assignment_id' => $assignmentId
                    ]);

                    return response()->json([
                        'success' => true,
                        'data' => $existingAssignment->toFlutterFormat(),
                        'message' => 'Assignment already exists and is synced',
                        'timestamp' => now()->toISOString()
                    ], 200);
                }
            }

            // Proceed with normal validation for new assignment
            $validated = $request->validate([
                'id' => 'required|string|unique:assignments,id', // Client-provided ID
                'teacher_id' => 'required|string|exists:teachers,id',
                'course_id' => 'nullable|string|exists:courses,id',
                'course_name' => 'nullable|string|max:255',
                'title' => 'required|string|max:255',
                'description' => 'nullable|string',
                'instructions' => 'nullable|string',
                'type' => 'required|in:assignment,exam,quiz,project,essay,homework,lab,presentation,discussion,group_work,research,coding,other',
                'status' => 'required|in:draft,active,completed,cancelled,archived',
                'due_date' => 'required|date',
                'start_date' => 'nullable|date',
                'max_points' => 'nullable|numeric|min:0',
                'passing_grade' => 'nullable|numeric|min:0',
                'estimated_minutes' => 'nullable|integer|min:0',
                'allow_late_submissions' => 'boolean',
                'late_penalty_percentage' => 'nullable|numeric|min:0|max:100',
                'attachments' => 'nullable|array',
                'allowed_file_types' => 'nullable|array',
                'max_file_size' => 'nullable|integer|min:0',
                'requires_submission_file' => 'boolean',
                'allow_multiple_attempts' => 'boolean',
                'max_attempts' => 'nullable|integer|min:1',
                'priority' => 'nullable|in:low,medium,high,urgent',
                'tags' => 'nullable|array',
                'rubric_id' => 'nullable|string',
                'is_published' => 'boolean',
                'enable_peer_review' => 'boolean',
                'peer_review_count' => 'nullable|integer|min:1',
                'questions' => 'nullable|array',
                'grading_method' => 'nullable|in:points,percentage,rubric,pass_fail',
                'auto_grade' => 'boolean',
                'external_url' => 'nullable|url',
                'visibility' => 'nullable|in:course,public,private',
                'group_ids' => 'nullable|array',
                'enable_discussion' => 'boolean',
                'discussion_prompt' => 'nullable|string',
                // Accept sync metadata from client
                'sync_status' => 'nullable|string',
                'sync_version' => 'nullable|integer|min:1',
                'last_synced_at' => 'nullable|date',
                'is_dirty' => 'nullable|boolean',
                'conflict_data' => 'nullable|json',
                'sync_hash' => 'nullable|string',
            ]);

            // Set defaults
            $validated['max_points'] = $validated['max_points'] ?? 100.00;
            $validated['passing_grade'] = $validated['passing_grade'] ?? 60.00;
            $validated['estimated_minutes'] = $validated['estimated_minutes'] ?? 60;
            $validated['allow_late_submissions'] = $validated['allow_late_submissions'] ?? true;
            $validated['requires_submission_file'] = $validated['requires_submission_file'] ?? false;
            $validated['allow_multiple_attempts'] = $validated['allow_multiple_attempts'] ?? false;
            $validated['priority'] = $validated['priority'] ?? 'medium';
            $validated['is_published'] = $validated['is_published'] ?? false;
            $validated['enable_peer_review'] = $validated['enable_peer_review'] ?? false;
            $validated['grading_method'] = $validated['grading_method'] ?? 'points';
            $validated['auto_grade'] = $validated['auto_grade'] ?? false;
            $validated['visibility'] = $validated['visibility'] ?? 'course';
            $validated['enable_discussion'] = $validated['enable_discussion'] ?? false;

            // Convert arrays to JSON strings for database storage
            $validated['attachments'] = isset($validated['attachments']) ? json_encode($validated['attachments']) : null;
            $validated['allowed_file_types'] = isset($validated['allowed_file_types']) ? json_encode($validated['allowed_file_types']) : null;
            $validated['tags'] = isset($validated['tags']) ? json_encode($validated['tags']) : null;
            $validated['questions'] = isset($validated['questions']) ? json_encode($validated['questions']) : null;
            $validated['group_ids'] = isset($validated['group_ids']) ? json_encode($validated['group_ids']) : null;

            // Set sync metadata - data is now synced when it reaches the API
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = $validated['sync_version'] ?? 1;
            $validated['last_synced_at'] = now();

            $assignment = Assignment::create($validated);

            Log::info('Assignment created', [
                'assignment_id' => $assignment->id,
                'title' => $assignment->title,
                'teacher_id' => $assignment->teacher_id
            ]);

            return response()->json([
                'success' => true,
                'data' => $assignment->toFlutterFormat(),
                'message' => 'Assignment created successfully',
                'timestamp' => now()->toISOString()
            ], 201);

        } catch (\Illuminate\Validation\ValidationException $e) {
            // Check if this is specifically an ID uniqueness error
            if (isset($e->errors()['id']) &&
                is_array($e->errors()['id']) &&
                count($e->errors()['id']) > 0 &&
                str_contains($e->errors()['id'][0], 'already been taken')) {

                // This shouldn't happen now with our pre-check, but handle it gracefully
                $assignmentId = $request->input('id');
                $existingAssignment = Assignment::find($assignmentId);

                if ($existingAssignment) {
                    Log::info('Validation caught existing assignment, returning existing data', [
                        'assignment_id' => $assignmentId
                    ]);

                    return response()->json([
                        'success' => true,
                        'data' => $existingAssignment->toFlutterFormat(),
                        'message' => 'Assignment already exists',
                        'timestamp' => now()->toISOString()
                    ], 200);
                }
            }

            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to create assignment', [
                'error' => $e->getMessage(),
                'input' => $request->all()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to create assignment',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Update an assignment
     * PUT /api/assignments/{id}
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $assignment = Assignment::find($id);

            if (!$assignment) {
                return response()->json([
                    'success' => false,
                    'error' => 'Assignment not found'
                ], 404);
            }

            $validated = $request->validate([
                'teacher_id' => 'sometimes|string|exists:teachers,id',
                'course_id' => 'sometimes|nullable|string|exists:courses,id',
                'course_name' => 'sometimes|nullable|string|max:255',
                'title' => 'sometimes|string|max:255',
                'description' => 'sometimes|nullable|string',
                'instructions' => 'sometimes|nullable|string',
                'type' => 'sometimes|in:assignment,exam,quiz,project,essay,homework,lab,presentation,discussion,group_work,research,coding,other',
                'status' => 'sometimes|in:draft,active,completed,cancelled,archived',
                'due_date' => 'sometimes|date',
                'start_date' => 'sometimes|nullable|date',
                'max_points' => 'sometimes|nullable|numeric|min:0',
                'passing_grade' => 'sometimes|nullable|numeric|min:0',
                'estimated_minutes' => 'sometimes|nullable|integer|min:0',
                'allow_late_submissions' => 'sometimes|boolean',
                'late_penalty_percentage' => 'sometimes|nullable|numeric|min:0|max:100',
                'attachments' => 'sometimes|nullable|array',
                'allowed_file_types' => 'sometimes|nullable|array',
                'max_file_size' => 'sometimes|nullable|integer|min:0',
                'requires_submission_file' => 'sometimes|boolean',
                'allow_multiple_attempts' => 'sometimes|boolean',
                'max_attempts' => 'sometimes|nullable|integer|min:1',
                'priority' => 'sometimes|nullable|in:low,medium,high,urgent',
                'tags' => 'sometimes|nullable|array',
                'rubric_id' => 'sometimes|nullable|string',
                'is_published' => 'sometimes|boolean',
                'enable_peer_review' => 'sometimes|boolean',
                'peer_review_count' => 'sometimes|nullable|integer|min:1',
                'questions' => 'sometimes|nullable|array',
                'grading_method' => 'sometimes|nullable|in:points,percentage,rubric,pass_fail',
                'auto_grade' => 'sometimes|boolean',
                'external_url' => 'sometimes|nullable|url',
                'visibility' => 'sometimes|nullable|in:course,public,private',
                'group_ids' => 'sometimes|nullable|array',
                'enable_discussion' => 'sometimes|boolean',
                'discussion_prompt' => 'sometimes|nullable|string',
                // Accept sync metadata from client
                'sync_status' => 'sometimes|string',
                'sync_version' => 'sometimes|integer|min:1',
                'last_synced_at' => 'sometimes|date',
                'is_dirty' => 'sometimes|boolean',
                'conflict_data' => 'sometimes|nullable|json',
                'sync_hash' => 'sometimes|nullable|string',
            ]);

            // Convert arrays to JSON strings for database storage
            if (isset($validated['attachments'])) {
                $validated['attachments'] = json_encode($validated['attachments']);
            }
            if (isset($validated['allowed_file_types'])) {
                $validated['allowed_file_types'] = json_encode($validated['allowed_file_types']);
            }
            if (isset($validated['tags'])) {
                $validated['tags'] = json_encode($validated['tags']);
            }
            if (isset($validated['questions'])) {
                $validated['questions'] = json_encode($validated['questions']);
            }
            if (isset($validated['group_ids'])) {
                $validated['group_ids'] = json_encode($validated['group_ids']);
            }

            // Update sync metadata - data is already synced when it reaches the API from client
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = $validated['sync_version'] ?? ($assignment->sync_version + 1);
            $validated['last_synced_at'] = now();

            $assignment->update($validated);

            Log::info('Assignment updated', [
                'assignment_id' => $assignment->id,
                'changes' => array_keys($validated)
            ]);

            return response()->json([
                'success' => true,
                'data' => $assignment->fresh()->toFlutterFormat(),
                'message' => 'Assignment updated successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to update assignment', [
                'assignment_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to update assignment',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Soft delete an assignment
     * DELETE /api/assignments/{id}
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $assignment = Assignment::find($id);

            if (!$assignment) {
                return response()->json([
                    'success' => false,
                    'error' => 'Assignment not found'
                ], 404);
            }

            // Soft delete - archive the assignment and update sync metadata
            $assignment->update([
                'status' => 'archived',
                'is_dirty' => 1,
                'sync_status' => 'pending',
                'sync_version' => $assignment->sync_version + 1,
                'last_synced_at' => now()
            ]);

            Log::info('Assignment soft deleted', ['assignment_id' => $id]);

            return response()->json([
                'success' => true,
                'message' => 'Assignment archived successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to delete assignment', [
                'assignment_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to delete assignment',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get assignments with sync status information
     * GET /api/assignments/sync/status
     */
    public function syncStatus(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');

            $query = Assignment::query();

            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            $assignments = $query->orderBy('updated_at', 'desc')->get();

            $syncStats = [
                'total' => $assignments->count(),
                'synced' => $assignments->where('sync_status', 'synced')->count(),
                'pending' => $assignments->where('sync_status', 'pending')->count(),
                'conflict' => $assignments->where('sync_status', 'conflict')->count(),
                'error' => $assignments->where('sync_status', 'error')->count(),
            ];

            return response()->json([
                'success' => true,
                'data' => $assignments->map(function ($assignment) {
                    return [
                        'id' => $assignment->id,
                        'title' => $assignment->title,
                        'type' => $assignment->type,
                        'status' => $assignment->status,
                        'priority' => $assignment->priority,
                        'sync_status' => $assignment->sync_status,
                        'is_dirty' => $assignment->is_dirty,
                        'sync_version' => $assignment->sync_version,
                        'last_synced_at' => $assignment->last_synced_at?->toISOString(),
                        'updated_at' => $assignment->updated_at->toISOString()
                    ];
                }),
                'stats' => $syncStats,
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to get assignment sync status', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to get assignment sync status',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Bulk update assignment sync status
     * POST /api/assignments/bulk-sync
     */
    public function bulkSync(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'assignment_ids' => 'required|array',
                'assignment_ids.*' => 'string|exists:assignments,id',
                'operation' => 'required|in:mark_dirty,mark_synced,force_sync'
            ]);

            $assignmentIds = $validated['assignment_ids'];
            $operation = $validated['operation'];

            $updated = 0;

            DB::transaction(function () use ($assignmentIds, $operation, &$updated) {
                foreach ($assignmentIds as $assignmentId) {
                    $assignment = Assignment::find($assignmentId);
                    if ($assignment) {
                        switch ($operation) {
                            case 'mark_dirty':
                                $assignment->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $assignment->sync_version + 1,
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'mark_synced':
                                $assignment->update([
                                    'is_dirty' => 0,
                                    'sync_status' => 'synced',
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'force_sync':
                                $assignment->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $assignment->sync_version + 1,
                                    'last_synced_at' => now(),
                                    'conflict_data' => null
                                ]);
                                break;
                        }
                        $updated++;
                    }
                }
            });

            Log::info('Assignment bulk sync operation completed', [
                'operation' => $operation,
                'assignment_count' => count($assignmentIds),
                'updated_count' => $updated
            ]);

            return response()->json([
                'success' => true,
                'message' => "Bulk {$operation} completed",
                'updated_count' => $updated,
                'total_requested' => count($assignmentIds),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Assignment bulk sync operation failed', [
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