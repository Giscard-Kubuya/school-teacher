<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\API\TeacherController;

/*
|--------------------------------------------------------------------------
| API Routes for School Teacher App - Teacher Module
|--------------------------------------------------------------------------
|
| Clean, focused API routes for teacher management with sync support
| Mirrors the course module pattern exactly
|
*/

// =============================================================================
// TEACHER MODULE HEALTH CHECK
// =============================================================================

Route::get('/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'School Teacher API - Teacher Module',
        'version' => '1.0.0',
        'features' => [
            'teacher_crud_operations',
            'teacher_authentication',
            'sync_support',
            'conflict_resolution',
            'university_specific_operations'
        ],
        'server_time' => now()->toISOString()
    ]);
});

// =============================================================================
// TEACHER API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'teachers'], function () {
    // Standard CRUD operations
    Route::get('/', [TeacherController::class, 'index'])->name('teachers.index');
    Route::post('/', [TeacherController::class, 'store'])->name('teachers.store');
    Route::get('/{id}', [TeacherController::class, 'show'])->name('teachers.show');
    Route::put('/{id}', [TeacherController::class, 'update'])->name('teachers.update');
    Route::delete('/{id}', [TeacherController::class, 'destroy'])->name('teachers.destroy');

    // Authentication endpoint
    Route::post('/login', [TeacherController::class, 'authenticate'])->name('teachers.login');

    // Additional teacher endpoints
    Route::get('/sync/status', [TeacherController::class, 'syncStatus'])->name('teachers.sync-status');
    Route::post('/bulk-sync', [TeacherController::class, 'bulkSync'])->name('teachers.bulk-sync');

    // Teacher-specific sync endpoints
    Route::prefix('sync')->group(function () {
        // Force sync for specific teacher
        Route::post('/{teacherId}/force', function (string $teacherId) {
            try {
                $teacher = DB::table('teachers')->where('id', $teacherId)->first();

                if (!$teacher) {
                    return response()->json([
                        'success' => false,
                        'error' => 'Teacher not found'
                    ], 404);
                }

                DB::table('teachers')
                    ->where('id', $teacherId)
                    ->update([
                        'is_dirty' => 1,
                        'sync_status' => 'pending',
                        'sync_version' => DB::raw('sync_version + 1'),
                        'last_synced_at' => now(),
                        'conflict_data' => null
                    ]);

                return response()->json([
                    'success' => true,
                    'message' => "Force sync initiated for teacher",
                    'teacher_id' => $teacherId,
                    'teacher' => [
                        'id' => $teacher->id,
                        'username' => $teacher->username,
                        'full_name' => $teacher->full_name
                    ],
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync teacher',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('teachers.sync.force');

        // Get sync conflicts for teachers
        Route::get('/conflicts', function () {
            try {
                $conflicts = DB::table('teachers')
                    ->where('sync_status', 'conflict')
                    ->whereNotNull('conflict_data')
                    ->select('id', 'username', 'full_name', 'email', 'conflict_data', 'updated_at')
                    ->get();

                return response()->json([
                    'success' => true,
                    'data' => $conflicts->map(function ($teacher) {
                        return [
                            'id' => $teacher->id,
                            'username' => $teacher->username,
                            'full_name' => $teacher->full_name,
                            'email' => $teacher->email,
                            'conflict_data' => json_decode($teacher->conflict_data, true),
                            'updated_at' => $teacher->updated_at
                        ];
                    }),
                    'count' => $conflicts->count(),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to get teacher sync conflicts',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('teachers.sync.conflicts');

        // Resolve specific teacher conflict
        Route::post('/conflicts/{teacherId}/resolve', function (Request $request, string $teacherId) {
            try {
                $validated = $request->validate([
                    'resolution' => 'required|in:server_wins,client_wins,manual_merge',
                    'merged_data' => 'sometimes|array'
                ]);

                $teacher = DB::table('teachers')->where('id', $teacherId)->first();
                if (!$teacher || $teacher->sync_status !== 'conflict') {
                    return response()->json([
                        'success' => false,
                        'error' => 'Teacher not found or not in conflict state'
                    ], 404);
                }

                $resolution = $validated['resolution'];
                $conflictData = json_decode($teacher->conflict_data, true);

                switch ($resolution) {
                    case 'server_wins':
                        DB::table('teachers')->where('id', $teacherId)->update([
                            'sync_status' => 'synced',
                            'is_dirty' => 0,
                            'conflict_data' => null,
                            'last_synced_at' => now()
                        ]);
                        break;

                    case 'client_wins':
                        if (isset($conflictData['client'])) {
                            $clientData = $conflictData['client'];
                            $clientData['sync_status'] = 'pending';
                            $clientData['is_dirty'] = 1;
                            $clientData['conflict_data'] = null;
                            $clientData['sync_version'] = ($teacher->sync_version ?? 1) + 1;
                            $clientData['last_synced_at'] = now();
                            DB::table('teachers')->where('id', $teacherId)->update($clientData);
                        }
                        break;

                    case 'manual_merge':
                        if (!isset($validated['merged_data'])) {
                            return response()->json([
                                'success' => false,
                                'error' => 'merged_data is required for manual_merge resolution'
                            ], 422);
                        }
                        $mergedData = $validated['merged_data'];
                        $mergedData['sync_status'] = 'pending';
                        $mergedData['is_dirty'] = 1;
                        $mergedData['conflict_data'] = null;
                        $mergedData['sync_version'] = ($teacher->sync_version ?? 1) + 1;
                        $mergedData['last_synced_at'] = now();
                        DB::table('teachers')->where('id', $teacherId)->update($mergedData);
                        break;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Teacher conflict resolved using {$resolution}",
                    'teacher_id' => $teacherId,
                    'resolution' => $resolution,
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to resolve teacher conflict',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('teachers.sync.resolve-conflict');

        // Force sync all teachers by university
        Route::post('/university/{university}/force', function (string $university) {
            try {
                $teachers = DB::table('teachers')
                    ->where('university', $university)
                    ->where('is_active', true)
                    ->get(['id', 'username', 'full_name']);

                $updated = 0;
                foreach ($teachers as $teacher) {
                    DB::table('teachers')
                        ->where('id', $teacher->id)
                        ->update([
                            'is_dirty' => 1,
                            'sync_status' => 'pending',
                            'sync_version' => DB::raw('sync_version + 1'),
                            'last_synced_at' => now(),
                            'conflict_data' => null
                        ]);
                    $updated++;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Force sync initiated for university teachers",
                    'university' => $university,
                    'teachers_updated' => $updated,
                    'teachers' => $teachers->map(fn($t) => [
                        'id' => $t->id,
                        'username' => $t->username,
                        'full_name' => $t->full_name
                    ]),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync university teachers',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('teachers.sync.force-university');
    });
});

// =============================================================================
// TEACHER MODULE INFORMATION
// =============================================================================

Route::get('/', function () {
    return response()->json([
        'name' => 'School Teacher API - Teacher Module',
        'version' => '1.0.0',
        'description' => 'Clean teacher management API with sync support',
        'endpoints' => [
            'health' => 'GET /api/teachers/health',
            'teachers' => [
                'list' => 'GET /api/teachers',
                'create' => 'POST /api/teachers',
                'show' => 'GET /api/teachers/{id}',
                'update' => 'PUT /api/teachers/{id}',
                'delete' => 'DELETE /api/teachers/{id}',
                'login' => 'POST /api/teachers/login',
                'sync_status' => 'GET /api/teachers/sync/status',
                'bulk_sync' => 'POST /api/teachers/bulk-sync',
                'force_sync' => 'POST /api/teachers/sync/{teacherId}/force',
                'force_sync_university' => 'POST /api/teachers/sync/university/{university}/force',
                'conflicts' => 'GET /api/teachers/sync/conflicts',
                'resolve_conflict' => 'POST /api/teachers/sync/conflicts/{teacherId}/resolve'
            ]
        ],
        'features' => [
            'teacher_crud' => 'Complete CRUD operations for teachers',
            'teacher_authentication' => 'Login and credential validation',
            'sync_support' => 'Sync metadata tracking for offline-first operations',
            'conflict_resolution' => 'Handle sync conflicts with multiple strategies',
            'university_specific' => 'University-scoped operations and bulk sync',
            'validation' => 'Comprehensive input validation',
            'error_handling' => 'Detailed error responses with logging'
        ],
        'server_time' => now()->toISOString()
    ]);
});

// =============================================================================
// FALLBACK FOR UNKNOWN TEACHER ROUTES
// =============================================================================

Route::fallback(function () {
    return response()->json([
        'success' => false,
        'error' => 'Teacher endpoint not found',
        'message' => 'This is the teacher module API. Use /api/teachers/* endpoints for teacher operations.',
        'available_endpoints' => [
            'GET /api/teachers' => 'API information',
            'GET /api/teachers/health' => 'Health check',
            'GET /api/teachers' => 'List teachers',
            'POST /api/teachers' => 'Create teacher',
            'GET /api/teachers/{id}' => 'Get teacher',
            'PUT /api/teachers/{id}' => 'Update teacher',
            'DELETE /api/teachers/{id}' => 'Delete teacher',
            'POST /api/teachers/login' => 'Authenticate teacher'
        ]
    ], 404);
});