<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Teacher;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Teacher Controller for CRUD operations with sync support
 * Mirrors the CourseController pattern exactly for teachers
 */
class TeacherController extends Controller
{
    /**
     * Get all teachers with filtering
     * GET /api/teachers
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $university = $request->query('university');
            $department = $request->query('department');
            $isActive = $request->query('is_active');
            $search = $request->query('search');
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Teacher::query();

            // Apply filters
            if ($university) {
                $query->where('university', $university);
            }

            if ($department) {
                $query->where('department', $department);
            }

            if ($isActive !== null) {
                $query->where('is_active', (bool) $isActive);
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
                    $q->where('full_name', 'like', "%{$search}%")
                      ->orWhere('username', 'like', "%{$search}%")
                      ->orWhere('email', 'like', "%{$search}%")
                      ->orWhere('department', 'like', "%{$search}%")
                      ->orWhere('university', 'like', "%{$search}%");
                });
            }

            $teachers = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Teachers retrieved', [
                'count' => $teachers->count(),
                'filters' => compact('university', 'department', 'isActive', 'search', 'syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $teachers->map(fn($teacher) => $teacher->toFlutterFormat()),
                'count' => $teachers->count(),
                'filters_applied' => array_filter(compact('university', 'department', 'isActive', 'search', 'syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve teachers', [
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve teachers',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get a specific teacher by ID
     * GET /api/teachers/{id}
     */
    public function show(string $id): JsonResponse
    {
        try {
            $teacher = Teacher::find($id);

            if (!$teacher) {
                return response()->json([
                    'success' => false,
                    'error' => 'Teacher not found'
                ], 404);
            }

            Log::info('Teacher retrieved', ['teacher_id' => $id]);

            return response()->json([
                'success' => true,
                'data' => $teacher->toFlutterFormat(),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve teacher', [
                'teacher_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create a new teacher
     * POST /api/teachers
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'id' => 'required|string|unique:teachers,id', // Client-provided ID
                'username' => 'required|string|max:50|unique:teachers,username',
                'email' => 'nullable|email|max:255|unique:teachers,email',
                'full_name' => 'required|string|max:255',
                'bio' => 'nullable|string',
                'university' => 'required|string|max:255',
                'department' => 'nullable|string|max:100',
                'password_hash' => 'required|string',
                'profile_image_path' => 'nullable|string',
                'is_active' => 'boolean'
            ]);

            // Password hash is already provided by the client

            // Set defaults
            $validated['is_active'] = $validated['is_active'] ?? true;

            // Set sync metadata - data is already synced when it reaches the API
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = 1;
            $validated['last_synced_at'] = now();

            $teacher = Teacher::create($validated);

            Log::info('Teacher created', [
                'teacher_id' => $teacher->id,
                'username' => $teacher->username,
                'email' => $teacher->email
            ]);

            return response()->json([
                'success' => true,
                'data' => $teacher->toFlutterFormat(),
                'message' => 'Teacher created successfully',
                'timestamp' => now()->toISOString()
            ], 201);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to create teacher', [
                'error' => $e->getMessage(),
                'input' => $request->except(['password_hash'])
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to create teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Update a teacher
     * PUT /api/teachers/{id}
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $teacher = Teacher::find($id);

            if (!$teacher) {
                return response()->json([
                    'success' => false,
                    'error' => 'Teacher not found'
                ], 404);
            }

            $validated = $request->validate([
                'username' => ['sometimes', 'string', 'max:50', Rule::unique('teachers')->ignore($id)],
                'email' => ['sometimes', 'email', 'max:255', Rule::unique('teachers')->ignore($id)],
                'full_name' => 'sometimes|string|max:255',
                'bio' => 'nullable|string',
                'university' => 'sometimes|string|max:255',
                'department' => 'nullable|string|max:100',
                'password_hash' => 'sometimes|string',
                'profile_image_path' => 'nullable|string',
                'is_active' => 'sometimes|boolean'
            ]);

            // Password hash is already provided by the client if included

            // Update sync metadata for immediate sync
            $validated['is_dirty'] = 1;
            $validated['sync_status'] = 'pending';
            $validated['sync_version'] = $teacher->sync_version + 1;
            $validated['last_synced_at'] = now();

            $teacher->update($validated);

            Log::info('Teacher updated', [
                'teacher_id' => $teacher->id,
                'changes' => array_keys($validated)
            ]);

            return response()->json([
                'success' => true,
                'data' => $teacher->fresh()->toFlutterFormat(),
                'message' => 'Teacher updated successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to update teacher', [
                'teacher_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to update teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Soft delete a teacher
     * DELETE /api/teachers/{id}
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $teacher = Teacher::find($id);

            if (!$teacher) {
                return response()->json([
                    'success' => false,
                    'error' => 'Teacher not found'
                ], 404);
            }

            // Soft delete - mark as inactive and update sync metadata
            $teacher->update([
                'is_active' => false,
                'is_dirty' => 1,
                'sync_status' => 'pending',
                'sync_version' => $teacher->sync_version + 1,
                'last_synced_at' => now()
            ]);

            Log::info('Teacher soft deleted', ['teacher_id' => $id]);

            return response()->json([
                'success' => true,
                'message' => 'Teacher deactivated successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to delete teacher', [
                'teacher_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to delete teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get teachers with sync status information
     * GET /api/teachers/sync-status
     */
    public function syncStatus(Request $request): JsonResponse
    {
        try {
            $university = $request->query('university');

            $query = Teacher::query();

            if ($university) {
                $query->where('university', $university);
            }

            $teachers = $query->orderBy('updated_at', 'desc')->get();

            $syncStats = [
                'total' => $teachers->count(),
                'synced' => $teachers->where('sync_status', 'synced')->count(),
                'pending' => $teachers->where('sync_status', 'pending')->count(),
                'conflict' => $teachers->where('sync_status', 'conflict')->count(),
                'error' => $teachers->where('sync_status', 'error')->count(),
            ];

            return response()->json([
                'success' => true,
                'data' => $teachers->map(function ($teacher) {
                    return [
                        'id' => $teacher->id,
                        'username' => $teacher->username,
                        'full_name' => $teacher->full_name,
                        'email' => $teacher->email,
                        'sync_status' => $teacher->sync_status,
                        'is_dirty' => $teacher->is_dirty,
                        'sync_version' => $teacher->sync_version,
                        'last_synced_at' => $teacher->last_synced_at?->toISOString(),
                        'updated_at' => $teacher->updated_at->toISOString()
                    ];
                }),
                'stats' => $syncStats,
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to get teacher sync status', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to get teacher sync status',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get teacher by username or email (for authentication)
     * POST /api/teachers/login
     */
    public function authenticate(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'identifier' => 'required|string', // username or email
                'password' => 'required|string'
            ]);

            $identifier = $validated['identifier'];
            $password = $validated['password'];

            // Find teacher by username or email
            $teacher = Teacher::where('username', $identifier)
                            ->orWhere('email', $identifier)
                            ->where('is_active', true)
                            ->first();

            if (!$teacher || !Hash::check($password, $teacher->password_hash)) {
                return response()->json([
                    'success' => false,
                    'error' => 'Invalid credentials'
                ], 401);
            }

            // Update last sync time for activity tracking
            $teacher->update(['last_synced_at' => now()]);

            Log::info('Teacher authenticated', [
                'teacher_id' => $teacher->id,
                'username' => $teacher->username
            ]);

            return response()->json([
                'success' => true,
                'data' => $teacher->toFlutterFormat(),
                'message' => 'Authentication successful',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Authentication failed', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Authentication failed',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Bulk update teacher sync status
     * POST /api/teachers/bulk-sync
     */
    public function bulkSync(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'teacher_ids' => 'required|array',
                'teacher_ids.*' => 'string|exists:teachers,id',
                'operation' => 'required|in:mark_dirty,mark_synced,force_sync'
            ]);

            $teacherIds = $validated['teacher_ids'];
            $operation = $validated['operation'];

            $updated = 0;

            DB::transaction(function () use ($teacherIds, $operation, &$updated) {
                foreach ($teacherIds as $teacherId) {
                    $teacher = Teacher::find($teacherId);
                    if ($teacher) {
                        switch ($operation) {
                            case 'mark_dirty':
                                $teacher->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $teacher->sync_version + 1,
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'mark_synced':
                                $teacher->update([
                                    'is_dirty' => 0,
                                    'sync_status' => 'synced',
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'force_sync':
                                $teacher->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $teacher->sync_version + 1,
                                    'last_synced_at' => now(),
                                    'conflict_data' => null
                                ]);
                                break;
                        }
                        $updated++;
                    }
                }
            });

            Log::info('Teacher bulk sync operation completed', [
                'operation' => $operation,
                'teacher_count' => count($teacherIds),
                'updated_count' => $updated
            ]);

            return response()->json([
                'success' => true,
                'message' => "Bulk {$operation} completed",
                'updated_count' => $updated,
                'total_requested' => count($teacherIds),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Teacher bulk sync operation failed', [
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