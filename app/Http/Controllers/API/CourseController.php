<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Course;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Course Controller for CRUD operations
 * Works alongside the sync system for comprehensive course management
 */
class CourseController extends Controller
{
    /**
     * Get all courses for a teacher
     * GET /api/courses
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');
            $status = $request->query('status');
            $category = $request->query('category');
            $level = $request->query('level');
            $semester = $request->query('semester');
            $academicYear = $request->query('academic_year');
            $search = $request->query('search');

            $query = Course::query();

            // Filter by teacher if provided
            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            // Apply filters
            if ($status) {
                $query->where('status', $status);
            }

            if ($category) {
                $query->where('category', $category);
            }

            if ($level) {
                $query->where('level', $level);
            }

            if ($semester) {
                $query->where('semester', $semester);
            }

            if ($academicYear) {
                $query->where('academic_year', $academicYear);
            }

            // Search functionality
            if ($search) {
                $query->where(function ($q) use ($search) {
                    $q->where('course_name', 'like', "%{$search}%")
                        ->orWhere('course_code', 'like', "%{$search}%")
                        ->orWhere('description', 'like', "%{$search}%")
                        ->orWhere('department', 'like', "%{$search}%");
                });
            }

            // Only active courses by default
            $query->where('is_active', true);

            $courses = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Courses retrieved', [
                'count' => $courses->count(),
                'teacher_id' => $teacherId,
                'filters' => compact('status', 'category', 'level', 'semester', 'academicYear', 'search')
            ]);

            return response()->json([
                'success' => true,
                'data' => $courses->map(fn($course) => $course->toFlutterFormat()),
                'count' => $courses->count(),
                'filters_applied' => array_filter(compact('status', 'category', 'level', 'semester', 'academicYear', 'search')),
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to retrieve courses', [
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve courses',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get a specific course by ID
     * GET /api/courses/{id}
     */
    public function show(string $id): JsonResponse
    {
        try {
            $course = Course::find($id);

            if (!$course) {
                return response()->json([
                    'success' => false,
                    'error' => 'Course not found'
                ], 404);
            }

            Log::info('Course retrieved', ['course_id' => $id]);

            return response()->json([
                'success' => true,
                'data' => $course->toFlutterFormat(),
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to retrieve course', [
                'course_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve course',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create a new course
     * POST /api/courses
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'id' => 'required|string|unique:courses,id', // Client-provided ID
                'teacher_id' => 'required|string',
                'course_code' => 'required|string|max:20',
                'course_name' => 'required|string|max:255',
                'department' => 'required|string|max:100',
                'semester' => 'required|string|max:20',
                'academic_year' => 'required|string|max:20',
                'credits' => 'integer|min:1|max:10',
                'description' => 'nullable|string',
                'max_students' => 'integer|min:1|max:500',
                'enrolled_students' => 'integer|min:0',
                'status' => ['string', Rule::in(['draft', 'active', 'completed', 'cancelled', 'archived'])],
                'category' => ['string', Rule::in(['core', 'elective', 'lab', 'project'])],
                'level' => ['string', Rule::in(['undergraduate', 'graduate', 'doctoral'])],
                'prerequisites' => 'nullable|array',
                'prerequisites.*' => 'string',
                'meetings' => 'nullable|array',
                'image_url' => 'nullable|url'
            ]);

            // Set defaults
            $validated['credits'] = $validated['credits'] ?? 3;
            $validated['max_students'] = $validated['max_students'] ?? 30;
            $validated['enrolled_students'] = $validated['enrolled_students'] ?? 0;
            $validated['status'] = $validated['status'] ?? 'draft';
            $validated['category'] = $validated['category'] ?? 'core';
            $validated['level'] = $validated['level'] ?? 'undergraduate';
            $validated['is_active'] = true;

            // Set sync metadata - data is already synced when it reaches the API
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = 1;
            $validated['last_synced_at'] = now();

            $course = Course::create($validated);

            Log::info('Course created', [
                'course_id' => $course->id,
                'course_code' => $course->course_code,
                'teacher_id' => $course->teacher_id
            ]);

            return response()->json([
                'success' => true,
                'data' => $course->toFlutterFormat(),
                'message' => 'Course created successfully',
                'timestamp' => now()->toISOString()
            ], 201);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);
        } catch (\Exception $e) {
            Log::error('Failed to create course', [
                'error' => $e->getMessage(),
                'input' => $request->all()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to create course',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Update a course
     * PUT /api/courses/{id}
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $course = Course::find($id);

            if (!$course) {
                return response()->json([
                    'success' => false,
                    'error' => 'Course not found'
                ], 404);
            }

            $validated = $request->validate([
                'course_code' => 'sometimes|string|max:20',
                'course_name' => 'sometimes|string|max:255',
                'department' => 'sometimes|string|max:100',
                'semester' => 'sometimes|string|max:20',
                'academic_year' => 'sometimes|string|max:20',
                'credits' => 'sometimes|integer|min:1|max:10',
                'description' => 'nullable|string',
                'max_students' => 'sometimes|integer|min:1|max:500',
                'enrolled_students' => 'sometimes|integer|min:0',
                'status' => ['sometimes', 'string', Rule::in(['draft', 'active', 'completed', 'cancelled', 'archived'])],
                'category' => ['sometimes', 'string', Rule::in(['core', 'elective', 'lab', 'project'])],
                'level' => ['sometimes', 'string', Rule::in(['undergraduate', 'graduate', 'doctoral'])],
                'prerequisites' => 'nullable|array',
                'prerequisites.*' => 'string',
                'meetings' => 'nullable|array',
                'image_url' => 'nullable|url',
                'is_active' => 'sometimes|boolean'
            ]);

            // Update sync metadata for immediate sync
            $validated['is_dirty'] = 1;
            $validated['sync_status'] = 'pending';
            $validated['sync_version'] = $course->sync_version + 1;
            $validated['last_synced_at'] = now();

            $course->update($validated);

            Log::info('Course updated', [
                'course_id' => $course->id,
                'changes' => array_keys($validated)
            ]);

            return response()->json([
                'success' => true,
                'data' => $course->fresh()->toFlutterFormat(),
                'message' => 'Course updated successfully',
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);
        } catch (\Exception $e) {
            Log::error('Failed to update course', [
                'course_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to update course',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Soft delete a course
     * DELETE /api/courses/{id}
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $course = Course::find($id);

            if (!$course) {
                return response()->json([
                    'success' => false,
                    'error' => 'Course not found'
                ], 404);
            }

            // Soft delete - mark as inactive and update sync metadata
            $course->update([
                'is_active' => false,
                'is_dirty' => 1,
                'sync_status' => 'pending',
                'sync_version' => $course->sync_version + 1,
                'last_synced_at' => now()
            ]);

            Log::info('Course soft deleted', ['course_id' => $id]);

            return response()->json([
                'success' => true,
                'message' => 'Course deleted successfully',
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to delete course', [
                'course_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to delete course',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get courses with sync status information
     * GET /api/courses/sync-status
     */
    public function syncStatus(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');

            $query = Course::query();

            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            $courses = $query->where('is_active', true)
                ->orderBy('updated_at', 'desc')
                ->get();

            $syncStats = [
                'total' => $courses->count(),
                'synced' => $courses->where('sync_status', 'synced')->count(),
                'pending' => $courses->where('sync_status', 'pending')->count(),
                'conflict' => $courses->where('sync_status', 'conflict')->count(),
                'error' => $courses->where('sync_status', 'error')->count(),
            ];

            return response()->json([
                'success' => true,
                'data' => $courses->map(function ($course) {
                    return [
                        'id' => $course->id,
                        'course_code' => $course->course_code,
                        'course_name' => $course->course_name,
                        'sync_status' => $course->sync_status,
                        'is_dirty' => $course->is_dirty,
                        'sync_version' => $course->sync_version,
                        'last_synced_at' => $course->last_synced_at?->toISOString(),
                        'updated_at' => $course->updated_at->toISOString()
                    ];
                }),
                'stats' => $syncStats,
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to get course sync status', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to get course sync status',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get courses by teacher with enrollment details
     * GET /api/courses/teacher/{teacherId}
     */
    public function byTeacher(string $teacherId, Request $request): JsonResponse
    {
        try {
            // Get filtering parameters
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Course::where('teacher_id', $teacherId)
                ->where('is_active', true);

            // Apply sync filtering for optimization
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            $courses = $query->with(['enrollments', 'assignments'])
                ->orderBy('updated_at', 'desc')
                ->get();

            $coursesWithDetails = $courses->map(function ($course) {
                $data = $course->toFlutterFormat();
                $data['total_assignments'] = $course->assignments->count();
                $data['active_enrollments'] = $course->enrollments->where('status', 'active')->count();
                return $data;
            });

            Log::info('Courses retrieved for teacher', [
                'teacher_id' => $teacherId,
                'count' => $courses->count(),
                'filters' => array_filter([
                    'sync_status' => $syncStatus,
                    'is_dirty' => $isDirty
                ])
            ]);

            return response()->json([
                'success' => true,
                'data' => $coursesWithDetails,
                'count' => $courses->count(),
                'teacher_id' => $teacherId,
                'filters_applied' => array_filter([
                    'sync_status' => $syncStatus,
                    'is_dirty' => $isDirty
                ]),
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to retrieve courses for teacher', [
                'teacher_id' => $teacherId,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve courses for teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Bulk update course sync status
     * POST /api/courses/bulk-sync
     */
    public function bulkSync(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'course_ids' => 'required|array',
                'course_ids.*' => 'string|exists:courses,id',
                'operation' => 'required|in:mark_dirty,mark_synced,force_sync'
            ]);

            $courseIds = $validated['course_ids'];
            $operation = $validated['operation'];

            $updated = 0;

            DB::transaction(function () use ($courseIds, $operation, &$updated) {
                foreach ($courseIds as $courseId) {
                    $course = Course::find($courseId);
                    if ($course) {
                        switch ($operation) {
                            case 'mark_dirty':
                                $course->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $course->sync_version + 1,
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'mark_synced':
                                $course->update([
                                    'is_dirty' => 0,
                                    'sync_status' => 'synced',
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'force_sync':
                                $course->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $course->sync_version + 1,
                                    'last_synced_at' => now(),
                                    'conflict_data' => null
                                ]);
                                break;
                        }
                        $updated++;
                    }
                }
            });

            Log::info('Bulk sync operation completed', [
                'operation' => $operation,
                'course_count' => count($courseIds),
                'updated_count' => $updated
            ]);

            return response()->json([
                'success' => true,
                'message' => "Bulk {$operation} completed",
                'updated_count' => $updated,
                'total_requested' => count($courseIds),
                'timestamp' => now()->toISOString()
            ]);
        } catch (\Exception $e) {
            Log::error('Bulk sync operation failed', [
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
