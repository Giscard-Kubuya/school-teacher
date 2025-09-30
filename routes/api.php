<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\API\CourseController;
use App\Http\Controllers\API\TeacherController;
use App\Http\Controllers\API\DocumentController;
use App\Http\Controllers\API\ScheduleController;
use App\Http\Controllers\API\AssignmentController;
use App\Http\Controllers\API\TransactionController;
use App\Http\Controllers\API\ProfileController;

/*
|--------------------------------------------------------------------------
| API Routes for School Teacher App - Course Module
|--------------------------------------------------------------------------
|
| Clean, focused API routes for course management with sync support
|
*/

// =============================================================================
// HEALTH CHECK & STATUS
// =============================================================================

Route::get('/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'School Teacher API - Course Module',
        'version' => '1.0.0',
        'features' => [
            'course_crud_operations',
            'sync_support',
            'conflict_resolution',
            'teacher_specific_operations'
        ],
        'server_time' => now()->toISOString()
    ]);
});

// =============================================================================
// COURSE API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'courses'], function () {
    // Standard CRUD operations
    Route::get('/', [CourseController::class, 'index'])->name('courses.index');
    Route::post('/', [CourseController::class, 'store'])->name('courses.store');
    Route::get('/{id}', [CourseController::class, 'show'])->name('courses.show');
    Route::put('/{id}', [CourseController::class, 'update'])->name('courses.update');
    Route::delete('/{id}', [CourseController::class, 'destroy'])->name('courses.destroy');

    // Additional course endpoints
    Route::get('/teacher/{teacherId}', [CourseController::class, 'byTeacher'])->name('courses.by-teacher');
    Route::get('/sync/status', [CourseController::class, 'syncStatus'])->name('courses.sync-status');
    Route::post('/bulk-sync', [CourseController::class, 'bulkSync'])->name('courses.bulk-sync');

    // Course-specific sync endpoints
    Route::prefix('sync')->group(function () {
        // Force sync for specific teacher courses
        Route::post('/teacher/{teacherId}/force', function (string $teacherId) {
            try {
                $courses = DB::table('courses')
                    ->where('teacher_id', $teacherId)
                    ->where('is_active', true)
                    ->get(['id', 'course_code', 'course_name']);

                $updated = 0;
                foreach ($courses as $course) {
                    DB::table('courses')
                        ->where('id', $course->id)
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
                    'message' => "Force sync initiated for teacher courses",
                    'teacher_id' => $teacherId,
                    'courses_updated' => $updated,
                    'courses' => $courses->map(fn($c) => [
                        'id' => $c->id,
                        'code' => $c->course_code,
                        'name' => $c->course_name
                    ]),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync teacher courses',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('courses.sync.force-teacher');

        // Get sync conflicts for courses
        Route::get('/conflicts', function () {
            try {
                $conflicts = DB::table('courses')
                    ->where('sync_status', 'conflict')
                    ->whereNotNull('conflict_data')
                    ->select('id', 'course_code', 'course_name', 'conflict_data', 'updated_at')
                    ->get();

                return response()->json([
                    'success' => true,
                    'data' => $conflicts->map(function ($course) {
                        return [
                            'id' => $course->id,
                            'course_code' => $course->course_code,
                            'course_name' => $course->course_name,
                            'conflict_data' => json_decode($course->conflict_data, true),
                            'updated_at' => $course->updated_at
                        ];
                    }),
                    'count' => $conflicts->count(),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to get course sync conflicts',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('courses.sync.conflicts');

        // Resolve specific course conflict
        Route::post('/conflicts/{courseId}/resolve', function (Request $request, string $courseId) {
            try {
                $validated = $request->validate([
                    'resolution' => 'required|in:server_wins,client_wins,manual_merge',
                    'merged_data' => 'sometimes|array'
                ]);

                $course = DB::table('courses')->where('id', $courseId)->first();
                if (!$course || $course->sync_status !== 'conflict') {
                    return response()->json([
                        'success' => false,
                        'error' => 'Course not found or not in conflict state'
                    ], 404);
                }

                $resolution = $validated['resolution'];
                $conflictData = json_decode($course->conflict_data, true);

                switch ($resolution) {
                    case 'server_wins':
                        DB::table('courses')->where('id', $courseId)->update([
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
                            $clientData['sync_version'] = ($course->sync_version ?? 1) + 1;
                            $clientData['last_synced_at'] = now();
                            DB::table('courses')->where('id', $courseId)->update($clientData);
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
                        $mergedData['sync_version'] = ($course->sync_version ?? 1) + 1;
                        $mergedData['last_synced_at'] = now();
                        DB::table('courses')->where('id', $courseId)->update($mergedData);
                        break;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Course conflict resolved using {$resolution}",
                    'course_id' => $courseId,
                    'resolution' => $resolution,
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to resolve course conflict',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('courses.sync.resolve-conflict');
    });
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
    });
});

// =============================================================================
// PROFILE API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'profiles'], function () {
    // Profile operations
    Route::get('/teacher/{teacherId}', [ProfileController::class, 'show'])->name('profiles.show');
    Route::post('/teacher/{teacherId}', [ProfileController::class, 'upsert'])->name('profiles.upsert');
    Route::delete('/teacher/{teacherId}', [ProfileController::class, 'destroy'])->name('profiles.destroy');
});

// =============================================================================
// DOCUMENT API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'documents'], function () {
    // Standard CRUD operations
    Route::get('/', [DocumentController::class, 'index'])->name('documents.index');
    Route::post('/', [DocumentController::class, 'store'])->name('documents.store');
    Route::get('/{id}', [DocumentController::class, 'show'])->name('documents.show');
    Route::put('/{id}', [DocumentController::class, 'update'])->name('documents.update');
    Route::delete('/{id}', [DocumentController::class, 'destroy'])->name('documents.destroy');

    // Additional document endpoints
    Route::get('/teacher/{teacherId}', [DocumentController::class, 'byTeacher'])->name('documents.by-teacher');
    Route::get('/sync/status', [DocumentController::class, 'syncStatus'])->name('documents.sync-status');
    Route::post('/bulk-sync', [DocumentController::class, 'bulkSync'])->name('documents.bulk-sync');

    // Document-specific sync endpoints
    Route::prefix('sync')->group(function () {
        // Force sync for specific teacher documents
        Route::post('/teacher/{teacherId}/force', function (string $teacherId) {
            try {
                $documents = DB::table('documents')
                    ->where('teacher_id', $teacherId)
                    ->where('is_active', true)
                    ->get(['id', 'title', 'type']);

                $updated = 0;
                foreach ($documents as $document) {
                    DB::table('documents')
                        ->where('id', $document->id)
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
                    'message' => "Force sync initiated for teacher documents",
                    'teacher_id' => $teacherId,
                    'documents_updated' => $updated,
                    'documents' => $documents->map(fn($d) => [
                        'id' => $d->id,
                        'title' => $d->title,
                        'type' => $d->type
                    ]),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync teacher documents',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('documents.sync.force-teacher');

        // Get sync conflicts for documents
        Route::get('/conflicts', function () {
            try {
                $conflicts = DB::table('documents')
                    ->where('sync_status', 'conflict')
                    ->whereNotNull('conflict_data')
                    ->select('id', 'title', 'type', 'conflict_data', 'updated_at')
                    ->get();

                return response()->json([
                    'success' => true,
                    'data' => $conflicts->map(function ($document) {
                        return [
                            'id' => $document->id,
                            'title' => $document->title,
                            'type' => $document->type,
                            'conflict_data' => json_decode($document->conflict_data, true),
                            'updated_at' => $document->updated_at
                        ];
                    }),
                    'count' => $conflicts->count(),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to get document sync conflicts',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('documents.sync.conflicts');

        // Resolve specific document conflict
        Route::post('/conflicts/{documentId}/resolve', function (Request $request, string $documentId) {
            try {
                $validated = $request->validate([
                    'resolution' => 'required|in:server_wins,client_wins,manual_merge',
                    'merged_data' => 'sometimes|array'
                ]);

                $document = DB::table('documents')->where('id', $documentId)->first();
                if (!$document || $document->sync_status !== 'conflict') {
                    return response()->json([
                        'success' => false,
                        'error' => 'Document not found or not in conflict state'
                    ], 404);
                }

                $resolution = $validated['resolution'];
                $conflictData = json_decode($document->conflict_data, true);

                switch ($resolution) {
                    case 'server_wins':
                        DB::table('documents')->where('id', $documentId)->update([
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
                            $clientData['sync_version'] = ($document->sync_version ?? 1) + 1;
                            $clientData['last_synced_at'] = now();
                            DB::table('documents')->where('id', $documentId)->update($clientData);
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
                        $mergedData['sync_version'] = ($document->sync_version ?? 1) + 1;
                        $mergedData['last_synced_at'] = now();
                        DB::table('documents')->where('id', $documentId)->update($mergedData);
                        break;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Document conflict resolved using {$resolution}",
                    'document_id' => $documentId,
                    'resolution' => $resolution,
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to resolve document conflict',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('documents.sync.resolve-conflict');
    });
});

// =============================================================================
// TRANSACTION API ENDPOINTS (FINANCE MODULE)
// =============================================================================

Route::group(['prefix' => 'transactions'], function () {
    // Standard CRUD operations
    Route::get('/', [TransactionController::class, 'index'])->name('transactions.index');
    Route::post('/', [TransactionController::class, 'store'])->name('transactions.store');
    Route::get('/{id}', [TransactionController::class, 'show'])->name('transactions.show');
    Route::put('/{id}', [TransactionController::class, 'update'])->name('transactions.update');
    Route::delete('/{id}', [TransactionController::class, 'destroy'])->name('transactions.destroy');

    // Additional transaction endpoints
    Route::get('/teacher/{teacherId}', [TransactionController::class, 'byTeacher'])->name('transactions.by-teacher');
    Route::get('/sync/status', [TransactionController::class, 'syncStatus'])->name('transactions.sync-status');
    Route::post('/bulk-sync', [TransactionController::class, 'bulkSync'])->name('transactions.bulk-sync');

    // Transaction-specific sync endpoints
    Route::prefix('sync')->group(function () {
        // Force sync for specific teacher transactions
        Route::post('/teacher/{teacherId}/force', function (string $teacherId) {
            try {
                $transactions = DB::table('transactions')
                    ->where('teacher_id', $teacherId)
                    ->whereNull('deleted_at')
                    ->get(['id', 'transaction_type', 'amount']);

                $updated = 0;
                foreach ($transactions as $transaction) {
                    DB::table('transactions')
                        ->where('id', $transaction->id)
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
                    'message' => "Force sync initiated for teacher transactions",
                    'teacher_id' => $teacherId,
                    'transactions_updated' => $updated,
                    'transactions' => $transactions->map(fn($t) => [
                        'id' => $t->id,
                        'type' => $t->transaction_type,
                        'amount' => $t->amount
                    ]),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync teacher transactions',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('transactions.sync.force-teacher');

        // Get sync conflicts for transactions
        Route::get('/conflicts', function () {
            try {
                $conflicts = DB::table('transactions')
                    ->where('sync_status', 'conflict')
                    ->whereNotNull('conflict_data')
                    ->select('id', 'transaction_type', 'amount', 'currency', 'conflict_data', 'updated_at')
                    ->get();

                return response()->json([
                    'success' => true,
                    'data' => $conflicts->map(function ($transaction) {
                        return [
                            'id' => $transaction->id,
                            'type' => $transaction->transaction_type,
                            'amount' => $transaction->amount,
                            'currency' => $transaction->currency,
                            'conflict_data' => json_decode($transaction->conflict_data, true),
                            'updated_at' => $transaction->updated_at
                        ];
                    }),
                    'count' => $conflicts->count(),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to get transaction sync conflicts',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('transactions.sync.conflicts');

        // Resolve specific transaction conflict
        Route::post('/conflicts/{transactionId}/resolve', function (Request $request, string $transactionId) {
            try {
                $validated = $request->validate([
                    'resolution' => 'required|in:server_wins,client_wins,manual_merge',
                    'merged_data' => 'sometimes|array'
                ]);

                $transaction = DB::table('transactions')->where('id', $transactionId)->first();
                if (!$transaction || $transaction->sync_status !== 'conflict') {
                    return response()->json([
                        'success' => false,
                        'error' => 'Transaction not found or not in conflict state'
                    ], 404);
                }

                $resolution = $validated['resolution'];
                $conflictData = json_decode($transaction->conflict_data, true);

                switch ($resolution) {
                    case 'server_wins':
                        DB::table('transactions')->where('id', $transactionId)->update([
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
                            $clientData['sync_version'] = ($transaction->sync_version ?? 1) + 1;
                            $clientData['last_synced_at'] = now();
                            DB::table('transactions')->where('id', $transactionId)->update($clientData);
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
                        $mergedData['sync_version'] = ($transaction->sync_version ?? 1) + 1;
                        $mergedData['last_synced_at'] = now();
                        DB::table('transactions')->where('id', $transactionId)->update($mergedData);
                        break;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Transaction conflict resolved using {$resolution}",
                    'transaction_id' => $transactionId,
                    'resolution' => $resolution,
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to resolve transaction conflict',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('transactions.sync.resolve-conflict');
    });
});

// =============================================================================
// ASSIGNMENT API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'assignments'], function () {
    // Standard CRUD operations
    Route::get('/', [AssignmentController::class, 'index'])->name('assignments.index');
    Route::post('/', [AssignmentController::class, 'store'])->name('assignments.store');
    Route::get('/{id}', [AssignmentController::class, 'show'])->name('assignments.show');
    Route::put('/{id}', [AssignmentController::class, 'update'])->name('assignments.update');
    Route::delete('/{id}', [AssignmentController::class, 'destroy'])->name('assignments.destroy');

    // Additional assignment endpoints
    Route::get('/teacher/{teacherId}', [AssignmentController::class, 'byTeacher'])->name('assignments.by-teacher');
    Route::get('/course/{courseId}', [AssignmentController::class, 'byCourse'])->name('assignments.by-course');
    Route::get('/sync/status', [AssignmentController::class, 'syncStatus'])->name('assignments.sync-status');
    Route::post('/bulk-sync', [AssignmentController::class, 'bulkSync'])->name('assignments.bulk-sync');

    // Assignment-specific sync endpoints
    Route::prefix('sync')->group(function () {
        // Force sync for specific teacher assignments
        Route::post('/teacher/{teacherId}/force', function (string $teacherId) {
            try {
                $assignments = DB::table('assignments')
                    ->where('teacher_id', $teacherId)
                    ->whereNull('deleted_at')
                    ->get(['id', 'title', 'type', 'status']);

                $updated = 0;
                foreach ($assignments as $assignment) {
                    DB::table('assignments')
                        ->where('id', $assignment->id)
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
                    'message' => "Force sync initiated for teacher assignments",
                    'teacher_id' => $teacherId,
                    'assignments_updated' => $updated,
                    'assignments' => $assignments->map(fn($a) => [
                        'id' => $a->id,
                        'title' => $a->title,
                        'type' => $a->type,
                        'status' => $a->status
                    ]),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to force sync teacher assignments',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('assignments.sync.force-teacher');

        // Get sync conflicts for assignments
        Route::get('/conflicts', function () {
            try {
                $conflicts = DB::table('assignments')
                    ->where('sync_status', 'conflict')
                    ->whereNotNull('conflict_data')
                    ->select('id', 'title', 'type', 'status', 'conflict_data', 'updated_at')
                    ->get();

                return response()->json([
                    'success' => true,
                    'data' => $conflicts->map(function ($assignment) {
                        return [
                            'id' => $assignment->id,
                            'title' => $assignment->title,
                            'type' => $assignment->type,
                            'status' => $assignment->status,
                            'conflict_data' => json_decode($assignment->conflict_data, true),
                            'updated_at' => $assignment->updated_at
                        ];
                    }),
                    'count' => $conflicts->count(),
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to get assignment sync conflicts',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('assignments.sync.conflicts');

        // Resolve specific assignment conflict
        Route::post('/conflicts/{assignmentId}/resolve', function (Request $request, string $assignmentId) {
            try {
                $validated = $request->validate([
                    'resolution' => 'required|in:server_wins,client_wins,manual_merge',
                    'merged_data' => 'sometimes|array'
                ]);

                $assignment = DB::table('assignments')->where('id', $assignmentId)->first();
                if (!$assignment || $assignment->sync_status !== 'conflict') {
                    return response()->json([
                        'success' => false,
                        'error' => 'Assignment not found or not in conflict state'
                    ], 404);
                }

                $resolution = $validated['resolution'];
                $conflictData = json_decode($assignment->conflict_data, true);

                switch ($resolution) {
                    case 'server_wins':
                        DB::table('assignments')->where('id', $assignmentId)->update([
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
                            $clientData['sync_version'] = ($assignment->sync_version ?? 1) + 1;
                            $clientData['last_synced_at'] = now();
                            DB::table('assignments')->where('id', $assignmentId)->update($clientData);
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
                        $mergedData['sync_version'] = ($assignment->sync_version ?? 1) + 1;
                        $mergedData['last_synced_at'] = now();
                        DB::table('assignments')->where('id', $assignmentId)->update($mergedData);
                        break;
                }

                return response()->json([
                    'success' => true,
                    'message' => "Assignment conflict resolved using {$resolution}",
                    'assignment_id' => $assignmentId,
                    'resolution' => $resolution,
                    'timestamp' => now()->toISOString()
                ]);

            } catch (\Exception $e) {
                return response()->json([
                    'success' => false,
                    'error' => 'Failed to resolve assignment conflict',
                    'message' => $e->getMessage()
                ], 500);
            }
        })->name('assignments.sync.resolve-conflict');
    });
});

// =============================================================================
// API INFORMATION
// =============================================================================

Route::get('/', function () {
    return response()->json([
        'name' => 'School Teacher API - Multi-Module System',
        'version' => '1.0.0',
        'description' => 'Comprehensive teacher and course management API with sync support',
        'endpoints' => [
            'health' => 'GET /api/health',
            'courses' => [
                'list' => 'GET /api/courses',
                'create' => 'POST /api/courses',
                'show' => 'GET /api/courses/{id}',
                'update' => 'PUT /api/courses/{id}',
                'delete' => 'DELETE /api/courses/{id}',
                'by_teacher' => 'GET /api/courses/teacher/{teacherId}',
                'sync_status' => 'GET /api/courses/sync/status',
                'bulk_sync' => 'POST /api/courses/bulk-sync',
                'force_sync_teacher' => 'POST /api/courses/sync/teacher/{teacherId}/force',
                'conflicts' => 'GET /api/courses/sync/conflicts',
                'resolve_conflict' => 'POST /api/courses/sync/conflicts/{courseId}/resolve'
            ],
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
                'conflicts' => 'GET /api/teachers/sync/conflicts',
                'resolve_conflict' => 'POST /api/teachers/sync/conflicts/{teacherId}/resolve'
            ],
            'documents' => [
                'list' => 'GET /api/documents',
                'create' => 'POST /api/documents',
                'show' => 'GET /api/documents/{id}',
                'update' => 'PUT /api/documents/{id}',
                'delete' => 'DELETE /api/documents/{id}',
                'by_teacher' => 'GET /api/documents/teacher/{teacherId}',
                'sync_status' => 'GET /api/documents/sync/status',
                'bulk_sync' => 'POST /api/documents/bulk-sync',
                'force_sync_teacher' => 'POST /api/documents/sync/teacher/{teacherId}/force',
                'conflicts' => 'GET /api/documents/sync/conflicts',
                'resolve_conflict' => 'POST /api/documents/sync/conflicts/{documentId}/resolve'
            ]
        ],
        'features' => [
            'course_crud' => 'Complete CRUD operations for courses',
            'document_crud' => 'Complete CRUD operations for documents',
            'sync_support' => 'Sync metadata tracking for offline-first operations',
            'conflict_resolution' => 'Handle sync conflicts with multiple strategies',
            'teacher_specific' => 'Teacher-scoped operations and bulk sync',
            'validation' => 'Comprehensive input validation',
            'error_handling' => 'Detailed error responses with logging'
        ],
        'server_time' => now()->toISOString()
    ]);
});

// =============================================================================
// SCHEDULE API ENDPOINTS
// =============================================================================

Route::group(['prefix' => 'schedules'], function () {
    // Standard CRUD operations
    Route::get('/', [ScheduleController::class, 'index'])->name('schedules.index');
    Route::post('/', [ScheduleController::class, 'store'])->name('schedules.store');
    Route::get('/{id}', [ScheduleController::class, 'show'])->name('schedules.show');
    Route::put('/{id}', [ScheduleController::class, 'update'])->name('schedules.update');
    Route::delete('/{id}', [ScheduleController::class, 'destroy'])->name('schedules.destroy');

    // Teacher-specific operations
    Route::get('/teacher/{teacherId}', [ScheduleController::class, 'getByTeacher'])->name('schedules.by-teacher');

    // Sync-specific endpoints
    Route::prefix('sync')->group(function () {
        // Get sync status for all schedules or filtered by teacher
        Route::get('/status', [ScheduleController::class, 'getSyncStatus'])->name('schedules.sync.status');

        // Force sync all schedules for a specific teacher
        Route::post('/teacher/{teacherId}/force', [ScheduleController::class, 'forceSyncTeacher'])->name('schedules.sync.force-teacher');

        // Get schedules with sync conflicts
        Route::get('/conflicts', [ScheduleController::class, 'getSyncConflicts'])->name('schedules.sync.conflicts');

        // Resolve a specific schedule conflict
        Route::post('/conflicts/{id}/resolve', [ScheduleController::class, 'resolveConflict'])->name('schedules.sync.resolve-conflict');
    });

    // Bulk operations
    Route::post('/bulk-sync', [ScheduleController::class, 'bulkSync'])->name('schedules.bulk-sync');
});

// =============================================================================
// FALLBACK FOR UNKNOWN ROUTES
// =============================================================================

Route::fallback(function () {
    return response()->json([
        'success' => false,
        'error' => 'Endpoint not found',
        'message' => 'This is the multi-module teacher API. Use /api/courses/*, /api/teachers/*, or /api/documents/* endpoints.',
        'available_endpoints' => [
            'GET /api' => 'API information',
            'GET /api/health' => 'Health check',
            'GET /api/courses' => 'List courses',
            'POST /api/courses' => 'Create course',
            'GET /api/courses/{id}' => 'Get course',
            'PUT /api/courses/{id}' => 'Update course',
            'DELETE /api/courses/{id}' => 'Delete course',
            'GET /api/teachers' => 'List teachers',
            'POST /api/teachers' => 'Create teacher',
            'GET /api/documents' => 'List documents',
            'POST /api/documents' => 'Create document',
            'GET /api/documents/{id}' => 'Get document',
            'PUT /api/documents/{id}' => 'Update document',
            'DELETE /api/documents/{id}' => 'Delete document'
        ]
    ], 404);
});