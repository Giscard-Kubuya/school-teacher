<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Transaction;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Transaction Controller for CRUD operations with sync support
 * Mirrors the Course/DocumentController pattern for transactions
 */
class TransactionController extends Controller
{
    /**
     * Get all transactions with filtering
     * GET /api/transactions
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');
            $type = $request->query('type');
            $status = $request->query('status');
            $paymentMethod = $request->query('payment_method');
            $fromDate = $request->query('from_date');
            $toDate = $request->query('to_date');
            $search = $request->query('search');
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Transaction::query();

            // Apply filters
            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            if ($type) {
                $query->where('transaction_type', $type);
            }

            if ($status) {
                $query->where('status', $status);
            }

            if ($paymentMethod) {
                $query->where('payment_method', $paymentMethod);
            }

            if ($fromDate) {
                $query->where('created_at', '>=', $fromDate);
            }

            if ($toDate) {
                $query->where('created_at', '<=', $toDate);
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
                    $q->where('description', 'like', "%{$search}%")
                      ->orWhere('reference', 'like', "%{$search}%");
                });
            }

            $transactions = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Transactions retrieved', [
                'count' => $transactions->count(),
                'filters' => compact('teacherId', 'type', 'status', 'paymentMethod', 'fromDate', 'toDate', 'search', 'syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $transactions->map(fn($transaction) => $transaction->toFlutterFormat()),
                'count' => $transactions->count(),
                'filters_applied' => array_filter(compact('teacherId', 'type', 'status', 'paymentMethod', 'fromDate', 'toDate', 'search', 'syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve transactions', [
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve transactions',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get transactions by teacher ID with filtering
     * GET /api/transactions/teacher/{teacherId}
     */
    public function byTeacher(string $teacherId, Request $request): JsonResponse
    {
        try {
            $syncStatus = $request->query('sync_status');
            $isDirty = $request->query('is_dirty');

            $query = Transaction::where('teacher_id', $teacherId);

            // Apply sync filtering for optimization
            if ($syncStatus) {
                $query->where('sync_status', $syncStatus);
            }

            if ($isDirty !== null) {
                $query->where('is_dirty', $isDirty ? 1 : 0);
            }

            $transactions = $query->orderBy('updated_at', 'desc')->get();

            Log::info('Transactions retrieved for teacher', [
                'teacher_id' => $teacherId,
                'count' => $transactions->count(),
                'filters' => compact('syncStatus', 'isDirty')
            ]);

            return response()->json([
                'success' => true,
                'data' => $transactions->map(fn($transaction) => $transaction->toFlutterFormat()),
                'count' => $transactions->count(),
                'teacher_id' => $teacherId,
                'filters_applied' => array_filter(compact('syncStatus', 'isDirty')),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve transactions for teacher', [
                'teacher_id' => $teacherId,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve transactions for teacher',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get a specific transaction by ID
     * GET /api/transactions/{id}
     */
    public function show(string $id): JsonResponse
    {
        try {
            $transaction = Transaction::find($id);

            if (!$transaction) {
                return response()->json([
                    'success' => false,
                    'error' => 'Transaction not found'
                ], 404);
            }

            Log::info('Transaction retrieved', ['transaction_id' => $id]);

            return response()->json([
                'success' => true,
                'data' => $transaction->toFlutterFormat(),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve transaction', [
                'transaction_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to retrieve transaction',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create a new transaction or update existing one with same ID (for sync)
     * POST /api/transactions
     */
    public function store(Request $request): JsonResponse
    {
        try {
            Log::info('TransactionController@store called', [
                'request_data' => $request->all(),
                'method' => $request->method(),
                'url' => $request->url()
            ]);

            // First, check if transaction with this ID already exists
            $transactionId = $request->input('id');
            $existingTransaction = null;

            if ($transactionId) {
                $existingTransaction = Transaction::find($transactionId);
            }

            // If transaction exists, check if we should update it instead of creating
            if ($existingTransaction) {
                // If the existing transaction has pending sync status or is dirty,
                // update it instead of throwing validation error
                if ($existingTransaction->sync_status === 'pending' || $existingTransaction->is_dirty) {
                    Log::info('Transaction exists with pending sync, updating instead of creating', [
                        'transaction_id' => $transactionId,
                        'existing_sync_status' => $existingTransaction->sync_status,
                        'existing_is_dirty' => $existingTransaction->is_dirty
                    ]);

                    return $this->update($request, $transactionId);
                } else {
                    // Transaction already exists and is synced, return existing
                    Log::info('Transaction already exists and is synced', [
                        'transaction_id' => $transactionId
                    ]);

                    return response()->json([
                        'success' => true,
                        'data' => $existingTransaction->toFlutterFormat(),
                        'message' => 'Transaction already exists and is synced',
                        'timestamp' => now()->toISOString()
                    ], 200);
                }
            }

            // Proceed with normal validation for new transaction
            $validated = $request->validate([
                'id' => 'required|string|unique:finance_transactions,id', // Client-provided ID
                'teacherId' => 'required|string',
                'type' => 'required|in:received,sent,refund,fee,penalty',
                'amount' => 'required|numeric|min:0',
                'currency' => 'required|string|max:3',
                'description' => 'nullable|string',
                'reference' => 'nullable|string',
                'status' => 'required|in:pending,completed,failed,cancelled',
                'paymentMethod' => 'required|in:cash,bankTransfer,mobilePayment,onlinePayment,other',
                'relatedStudentId' => 'nullable|string',
                'relatedCourseId' => 'nullable|string',
                'relatedSyllabusId' => 'nullable|string',
                'fromAccountId' => 'nullable|string',
                'toAccountId' => 'nullable|string',
                'metadata' => 'nullable|array',
                'completedAt' => 'nullable|date',
                // Accept sync metadata from client
                'syncStatus' => 'nullable|string',
                'syncVersion' => 'nullable|integer|min:1',
                'lastSyncedAt' => 'nullable|date',
                'isDirty' => 'nullable|boolean',
                'conflictData' => 'nullable|array',
                'syncHash' => 'nullable|string',
            ]);

            // Map camelCase to snake_case for database
            $validated['teacher_id'] = $validated['teacherId'];
            unset($validated['teacherId']);

            $validated['transaction_type'] = $validated['type'];
            unset($validated['type']);

            $validated['payment_method'] = $validated['paymentMethod'];
            unset($validated['paymentMethod']);

            $validated['reference_number'] = $validated['reference'] ?? null;
            unset($validated['reference']);

            if (isset($validated['relatedStudentId'])) {
                $validated['student_id'] = $validated['relatedStudentId'];
                unset($validated['relatedStudentId']);
            }

            if (isset($validated['relatedCourseId'])) {
                $validated['course_id'] = $validated['relatedCourseId'];
                unset($validated['relatedCourseId']);
            }

            if (isset($validated['relatedSyllabusId'])) {
                $validated['syllabus_id'] = $validated['relatedSyllabusId'];
                unset($validated['relatedSyllabusId']);
            }

            if (isset($validated['fromAccountId'])) {
                $validated['from_account_id'] = $validated['fromAccountId'];
                unset($validated['fromAccountId']);
            }

            if (isset($validated['toAccountId'])) {
                $validated['to_account_id'] = $validated['toAccountId'];
                unset($validated['toAccountId']);
            }

            if (isset($validated['completedAt'])) {
                $validated['processed_at'] = $validated['completedAt'];
                unset($validated['completedAt']);
            }

            if (isset($validated['metadata'])) {
                $validated['notes'] = $validated['metadata'];
                unset($validated['metadata']);
            }

            // Map sync metadata
            if (isset($validated['syncStatus'])) {
                $validated['sync_status'] = $validated['syncStatus'];
                unset($validated['syncStatus']);
            }

            if (isset($validated['syncVersion'])) {
                $validated['sync_version'] = $validated['syncVersion'];
                unset($validated['syncVersion']);
            }

            if (isset($validated['lastSyncedAt'])) {
                $validated['last_synced_at'] = $validated['lastSyncedAt'];
                unset($validated['lastSyncedAt']);
            }

            if (isset($validated['isDirty'])) {
                $validated['is_dirty'] = $validated['isDirty'] ? 1 : 0;
                unset($validated['isDirty']);
            }

            if (isset($validated['conflictData'])) {
                $validated['conflict_data'] = $validated['conflictData'];
                unset($validated['conflictData']);
            }

            if (isset($validated['syncHash'])) {
                $validated['sync_hash'] = $validated['syncHash'];
                unset($validated['syncHash']);
            }

            // Set sync metadata - data is now synced when it reaches the API
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = $validated['sync_version'] ?? 1;
            $validated['last_synced_at'] = now();

            $transaction = Transaction::create($validated);

            Log::info('Transaction created', [
                'transaction_id' => $transaction->id,
                'type' => $transaction->transaction_type,
                'teacher_id' => $transaction->teacher_id
            ]);

            return response()->json([
                'success' => true,
                'data' => $transaction->toFlutterFormat(),
                'message' => 'Transaction created successfully',
                'timestamp' => now()->toISOString()
            ], 201);

        } catch (\Illuminate\Validation\ValidationException $e) {
            // Check if this is specifically an ID uniqueness error
            if (isset($e->errors()['id']) &&
                is_array($e->errors()['id']) &&
                count($e->errors()['id']) > 0 &&
                str_contains($e->errors()['id'][0], 'already been taken')) {

                $transactionId = $request->input('id');
                $existingTransaction = Transaction::find($transactionId);

                if ($existingTransaction) {
                    Log::info('Validation caught existing transaction, returning existing data', [
                        'transaction_id' => $transactionId
                    ]);

                    return response()->json([
                        'success' => true,
                        'data' => $existingTransaction->toFlutterFormat(),
                        'message' => 'Transaction already exists',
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
            Log::error('Failed to create transaction', [
                'error' => $e->getMessage(),
                'input' => $request->all()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to create transaction',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Update a transaction
     * PUT /api/transactions/{id}
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $transaction = Transaction::find($id);

            if (!$transaction) {
                return response()->json([
                    'success' => false,
                    'error' => 'Transaction not found'
                ], 404);
            }

            $validated = $request->validate([
                'teacherId' => 'sometimes|string',
                'type' => 'sometimes|in:received,sent,refund,fee,penalty',
                'amount' => 'sometimes|numeric|min:0',
                'currency' => 'sometimes|string|max:3',
                'description' => 'sometimes|nullable|string',
                'reference' => 'sometimes|nullable|string',
                'status' => 'sometimes|in:pending,completed,failed,cancelled',
                'paymentMethod' => 'sometimes|in:cash,bankTransfer,mobilePayment,onlinePayment,other',
                'relatedStudentId' => 'sometimes|nullable|string',
                'relatedCourseId' => 'sometimes|nullable|string',
                'relatedSyllabusId' => 'sometimes|nullable|string',
                'fromAccountId' => 'sometimes|nullable|string',
                'toAccountId' => 'sometimes|nullable|string',
                'metadata' => 'sometimes|nullable|array',
                'completedAt' => 'sometimes|nullable|date',
                // Accept sync metadata from client
                'syncStatus' => 'sometimes|string',
                'syncVersion' => 'sometimes|integer|min:1',
                'lastSyncedAt' => 'sometimes|date',
                'isDirty' => 'sometimes|boolean',
                'conflictData' => 'sometimes|nullable|array',
                'syncHash' => 'sometimes|nullable|string',
            ]);

            // Map camelCase to snake_case
            if (isset($validated['teacherId'])) {
                $validated['teacher_id'] = $validated['teacherId'];
                unset($validated['teacherId']);
            }

            if (isset($validated['type'])) {
                $validated['transaction_type'] = $validated['type'];
                unset($validated['type']);
            }

            if (isset($validated['paymentMethod'])) {
                $validated['payment_method'] = $validated['paymentMethod'];
                unset($validated['paymentMethod']);
            }

            if (isset($validated['reference'])) {
                $validated['reference_number'] = $validated['reference'];
                unset($validated['reference']);
            }

            if (isset($validated['relatedStudentId'])) {
                $validated['student_id'] = $validated['relatedStudentId'];
                unset($validated['relatedStudentId']);
            }

            if (isset($validated['relatedCourseId'])) {
                $validated['course_id'] = $validated['relatedCourseId'];
                unset($validated['relatedCourseId']);
            }

            if (isset($validated['relatedSyllabusId'])) {
                $validated['syllabus_id'] = $validated['relatedSyllabusId'];
                unset($validated['relatedSyllabusId']);
            }

            if (isset($validated['fromAccountId'])) {
                $validated['from_account_id'] = $validated['fromAccountId'];
                unset($validated['fromAccountId']);
            }

            if (isset($validated['toAccountId'])) {
                $validated['to_account_id'] = $validated['toAccountId'];
                unset($validated['toAccountId']);
            }

            if (isset($validated['completedAt'])) {
                $validated['processed_at'] = $validated['completedAt'];
                unset($validated['completedAt']);
            }

            if (isset($validated['metadata'])) {
                $validated['notes'] = $validated['metadata'];
                unset($validated['metadata']);
            }

            // Map sync metadata
            if (isset($validated['syncStatus'])) {
                $validated['sync_status'] = $validated['syncStatus'];
                unset($validated['syncStatus']);
            }

            if (isset($validated['syncVersion'])) {
                $validated['sync_version'] = $validated['syncVersion'];
                unset($validated['syncVersion']);
            }

            if (isset($validated['lastSyncedAt'])) {
                $validated['last_synced_at'] = $validated['lastSyncedAt'];
                unset($validated['lastSyncedAt']);
            }

            if (isset($validated['isDirty'])) {
                $validated['is_dirty'] = $validated['isDirty'] ? 1 : 0;
                unset($validated['isDirty']);
            }

            if (isset($validated['conflictData'])) {
                $validated['conflict_data'] = $validated['conflictData'];
                unset($validated['conflictData']);
            }

            if (isset($validated['syncHash'])) {
                $validated['sync_hash'] = $validated['syncHash'];
                unset($validated['syncHash']);
            }

            // Update sync metadata - data is already synced when it reaches the API from client
            $validated['is_dirty'] = 0;
            $validated['sync_status'] = 'synced';
            $validated['sync_version'] = $validated['sync_version'] ?? ($transaction->sync_version + 1);
            $validated['last_synced_at'] = now();

            $transaction->update($validated);

            Log::info('Transaction updated', [
                'transaction_id' => $transaction->id,
                'changes' => array_keys($validated)
            ]);

            return response()->json([
                'success' => true,
                'data' => $transaction->fresh()->toFlutterFormat(),
                'message' => 'Transaction updated successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'error' => 'Validation failed',
                'errors' => $e->errors()
            ], 422);

        } catch (\Exception $e) {
            Log::error('Failed to update transaction', [
                'transaction_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to update transaction',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Soft delete a transaction
     * DELETE /api/transactions/{id}
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $transaction = Transaction::find($id);

            if (!$transaction) {
                return response()->json([
                    'success' => false,
                    'error' => 'Transaction not found'
                ], 404);
            }

            // Soft delete - mark as cancelled and update sync metadata
            $transaction->update([
                'status' => 'cancelled',
                'is_dirty' => 1,
                'sync_status' => 'pending',
                'sync_version' => $transaction->sync_version + 1,
                'last_synced_at' => now()
            ]);

            Log::info('Transaction soft deleted', ['transaction_id' => $id]);

            return response()->json([
                'success' => true,
                'message' => 'Transaction cancelled successfully',
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to delete transaction', [
                'transaction_id' => $id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to delete transaction',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get transactions with sync status information
     * GET /api/transactions/sync/status
     */
    public function syncStatus(Request $request): JsonResponse
    {
        try {
            $teacherId = $request->query('teacher_id');

            $query = Transaction::query();

            if ($teacherId) {
                $query->where('teacher_id', $teacherId);
            }

            $transactions = $query->orderBy('updated_at', 'desc')->get();

            $syncStats = [
                'total' => $transactions->count(),
                'synced' => $transactions->where('sync_status', 'synced')->count(),
                'pending' => $transactions->where('sync_status', 'pending')->count(),
                'conflict' => $transactions->where('sync_status', 'conflict')->count(),
                'error' => $transactions->where('sync_status', 'error')->count(),
            ];

            return response()->json([
                'success' => true,
                'data' => $transactions->map(function ($transaction) {
                    return [
                        'id' => $transaction->id,
                        'type' => $transaction->transaction_type,
                        'amount' => $transaction->amount,
                        'currency' => $transaction->currency,
                        'sync_status' => $transaction->sync_status,
                        'is_dirty' => $transaction->is_dirty,
                        'sync_version' => $transaction->sync_version,
                        'last_synced_at' => $transaction->last_synced_at?->toISOString(),
                        'updated_at' => $transaction->updated_at->toISOString()
                    ];
                }),
                'stats' => $syncStats,
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Failed to get transaction sync status', [
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'error' => 'Failed to get transaction sync status',
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Bulk update transaction sync status
     * POST /api/transactions/bulk-sync
     */
    public function bulkSync(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'transaction_ids' => 'required|array',
                'transaction_ids.*' => 'string|exists:transactions,id',
                'operation' => 'required|in:mark_dirty,mark_synced,force_sync'
            ]);

            $transactionIds = $validated['transaction_ids'];
            $operation = $validated['operation'];

            $updated = 0;

            DB::transaction(function () use ($transactionIds, $operation, &$updated) {
                foreach ($transactionIds as $transactionId) {
                    $transaction = Transaction::find($transactionId);
                    if ($transaction) {
                        switch ($operation) {
                            case 'mark_dirty':
                                $transaction->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $transaction->sync_version + 1,
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'mark_synced':
                                $transaction->update([
                                    'is_dirty' => 0,
                                    'sync_status' => 'synced',
                                    'last_synced_at' => now()
                                ]);
                                break;

                            case 'force_sync':
                                $transaction->update([
                                    'is_dirty' => 1,
                                    'sync_status' => 'pending',
                                    'sync_version' => $transaction->sync_version + 1,
                                    'last_synced_at' => now(),
                                    'conflict_data' => null
                                ]);
                                break;
                        }
                        $updated++;
                    }
                }
            });

            Log::info('Transaction bulk sync operation completed', [
                'operation' => $operation,
                'transaction_count' => count($transactionIds),
                'updated_count' => $updated
            ]);

            return response()->json([
                'success' => true,
                'message' => "Bulk {$operation} completed",
                'updated_count' => $updated,
                'total_requested' => count($transactionIds),
                'timestamp' => now()->toISOString()
            ]);

        } catch (\Exception $e) {
            Log::error('Transaction bulk sync operation failed', [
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