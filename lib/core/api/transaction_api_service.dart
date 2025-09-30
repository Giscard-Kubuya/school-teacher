import 'package:flutter/foundation.dart';
import '../models/finance.dart';
import 'api_service.dart';

/// Transaction-specific API service for bidirectional sync
/// Mirrors the Course/DocumentApiService pattern for transactions
class TransactionApiService {
  static final TransactionApiService _instance =
      TransactionApiService._internal();
  factory TransactionApiService() => _instance;
  TransactionApiService._internal();

  static TransactionApiService get instance => _instance;
  final ApiService _api = ApiService.instance;

  // =============================================================================
  // BASIC CRUD OPERATIONS
  // =============================================================================

  /// Get all transactions with filtering
  /// GET /api/transactions
  Future<ApiResponse<List<Transaction>>> getTransactions({
    String? teacherId,
    String? type,
    String? status,
    String? paymentMethod,
    DateTime? fromDate,
    DateTime? toDate,
    String? search,
    String? syncStatus,
    bool? isDirty,
  }) async {
    final queryParams = <String, String>{};

    // Apply filters
    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (type != null) queryParams['type'] = type;
    if (status != null) queryParams['status'] = status;
    if (paymentMethod != null) queryParams['payment_method'] = paymentMethod;
    if (fromDate != null) queryParams['from_date'] = fromDate.toIso8601String();
    if (toDate != null) queryParams['to_date'] = toDate.toIso8601String();
    if (search != null) queryParams['search'] = search;

    // Apply sync filtering for optimization
    if (syncStatus != null) {
      queryParams['sync_status'] = syncStatus;
    }

    if (isDirty != null) {
      queryParams['is_dirty'] = isDirty.toString();
    }

    final response = await _api.get('/transactions', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final transactionsData = data['data'] as List;
        final transactions =
            transactionsData.map((json) => Transaction.fromJson(json)).toList();

        debugPrint('💰 Fetched ${transactions.length} transactions from API');
        return ApiResponse.success(transactions);
      } catch (e) {
        debugPrint('❌ Error parsing transactions: $e');
        return ApiResponse.error('Failed to parse transactions data');
      }
    }

    return ApiResponse.error(
        response.error ?? 'Failed to fetch transactions');
  }

  /// Get transactions by teacher with optional filtering
  /// GET /api/transactions/teacher/{teacherId}
  Future<ApiResponse<List<Transaction>>> getTransactionsByTeacher(
    String teacherId, {
    String? syncStatus,
    bool? isDirty,
    bool onlyPendingSync = false,
  }) async {
    final queryParams = <String, String>{};

    // Add filtering parameters to only fetch data that needs syncing
    if (onlyPendingSync) {
      queryParams['sync_status'] = 'pending'; // Only fetch pending data
    } else if (syncStatus != null) {
      queryParams['sync_status'] = syncStatus;
    }

    if (isDirty != null) {
      queryParams['is_dirty'] = isDirty.toString();
    }

    final response = await _api.get('/transactions/teacher/$teacherId',
        queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final transactionsData = data['data'] as List;
        final transactions =
            transactionsData.map((json) => Transaction.fromJson(json)).toList();

        final filterInfo = onlyPendingSync
            ? ' (pending only)'
            : syncStatus != null
                ? ' (sync_status: $syncStatus)'
                : '';
        debugPrint(
            '💰 Fetched ${transactions.length} transactions for teacher $teacherId$filterInfo');
        return ApiResponse.success(transactions);
      } catch (e) {
        debugPrint('❌ Error parsing teacher transactions: $e');
        return ApiResponse.error('Failed to parse teacher transactions data');
      }
    }

    return ApiResponse.error(
        response.error ?? 'Failed to fetch teacher transactions');
  }

  /// Get specific transaction by ID
  /// GET /api/transactions/{id}
  Future<ApiResponse<Transaction>> getTransaction(String transactionId) async {
    final response = await _api.get('/transactions/$transactionId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final transactionData = data['data'] as Map<String, dynamic>;
        final transaction = Transaction.fromJson(transactionData);

        debugPrint('💰 Fetched transaction: ${transaction.description}');
        return ApiResponse.success(transaction);
      } catch (e) {
        debugPrint('❌ Error parsing transaction: $e');
        return ApiResponse.error('Failed to parse transaction data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch transaction');
  }

  /// Create new transaction
  /// POST /api/transactions
  Future<ApiResponse<Transaction>> createTransaction(Transaction transaction,
      {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.post('/transactions',
        body: transaction.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final transactionData = data['data'] as Map<String, dynamic>;
        final createdTransaction = Transaction.fromJson(transactionData);

        debugPrint('✅ Created transaction: ${createdTransaction.description}');
        return ApiResponse.success(createdTransaction);
      } catch (e) {
        debugPrint('❌ Error parsing created transaction: $e');
        return ApiResponse.error('Failed to parse created transaction data');
      }
    }

    return ApiResponse.error(
        response.error ?? 'Failed to create transaction');
  }

  /// Update existing transaction
  /// PUT /api/transactions/{id}
  Future<ApiResponse<Transaction>> updateTransaction(Transaction transaction,
      {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.put('/transactions/${transaction.id}',
        body: transaction.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final transactionData = data['data'] as Map<String, dynamic>;
        final updatedTransaction = Transaction.fromJson(transactionData);

        debugPrint('✅ Updated transaction: ${updatedTransaction.description}');
        return ApiResponse.success(updatedTransaction);
      } catch (e) {
        debugPrint('❌ Error parsing updated transaction: $e');
        return ApiResponse.error('Failed to parse updated transaction data');
      }
    }

    return ApiResponse.error(
        response.error ?? 'Failed to update transaction');
  }

  /// Delete transaction (soft delete)
  /// DELETE /api/transactions/{id}
  Future<ApiResponse<bool>> deleteTransaction(String transactionId) async {
    final response = await _api.delete('/transactions/$transactionId');

    if (response.success) {
      debugPrint('✅ Deleted transaction: $transactionId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(
        response.error ?? 'Failed to delete transaction');
  }

  // =============================================================================
  // SYNC-SPECIFIC OPERATIONS
  // =============================================================================

  /// Get sync status for transactions
  /// GET /api/transactions/sync/status
  Future<ApiResponse<TransactionSyncStatus>> getSyncStatus(
      {String? teacherId}) async {
    final queryParams = <String, String>{};
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response =
        await _api.get('/transactions/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final syncStatus = TransactionSyncStatus.fromMap(data);

        debugPrint('📊 Sync status: ${syncStatus.stats}');
        return ApiResponse.success(syncStatus);
      } catch (e) {
        debugPrint('❌ Error parsing sync status: $e');
        return ApiResponse.error('Failed to parse sync status');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync status');
  }

  /// Force sync all transactions for a teacher
  /// POST /api/transactions/sync/teacher/{teacherId}/force
  Future<ApiResponse<bool>> forceSyncTeacherTransactions(
      String teacherId) async {
    final response =
        await _api.post('/transactions/sync/teacher/$teacherId/force');

    if (response.success) {
      final data = response.data as Map<String, dynamic>;
      final updatedCount = data['transactions_updated'] as int;

      debugPrint(
          '🔄 Force synced $updatedCount transactions for teacher $teacherId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(
        response.error ?? 'Failed to force sync transactions');
  }

  /// Get transactions with sync conflicts
  /// GET /api/transactions/sync/conflicts
  Future<ApiResponse<List<TransactionConflict>>> getSyncConflicts() async {
    final response = await _api.get('/transactions/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflictsData = data['data'] as List;
        final conflicts = conflictsData
            .map((json) => TransactionConflict.fromMap(json))
            .toList();

        debugPrint('⚠️ Found ${conflicts.length} transaction conflicts');
        return ApiResponse.success(conflicts);
      } catch (e) {
        debugPrint('❌ Error parsing conflicts: $e');
        return ApiResponse.error('Failed to parse conflicts data');
      }
    }

    return ApiResponse.error(
        response.error ?? 'Failed to get sync conflicts');
  }

  /// Resolve a specific transaction conflict
  /// POST /api/transactions/sync/conflicts/{transactionId}/resolve
  Future<ApiResponse<bool>> resolveConflict(
    String transactionId,
    ConflictResolution resolution, {
    Transaction? mergedTransaction,
  }) async {
    final body = <String, dynamic>{
      'resolution': resolution.name,
    };

    if (resolution == ConflictResolution.manualMerge &&
        mergedTransaction != null) {
      body['merged_data'] = mergedTransaction.toApiMap();
    }

    final response = await _api.post(
        '/transactions/sync/conflicts/$transactionId/resolve',
        body: body);

    if (response.success) {
      debugPrint(
          '✅ Resolved conflict for transaction $transactionId using ${resolution.name}');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve conflict');
  }

  // =============================================================================
  // BIDIRECTIONAL SYNC OPERATIONS
  // =============================================================================

  /// Perform bidirectional sync for pending transactions
  /// GET /api/transactions/teacher/{teacherId}/sync
  Future<ApiResponse<TransactionSyncResult>> performBidirectionalSync(
      String teacherId) async {
    debugPrint('🔄 Starting bidirectional sync for teacher: $teacherId');

    try {
      // Step 1: Check connectivity
      final isConnected = await _api.checkConnectivity();
      if (!isConnected) {
        return ApiResponse.error('No internet connection available');
      }

      // Step 2: Get current server transactions for this teacher (optimized - only pending)
      final serverResponse =
          await getTransactionsByTeacher(teacherId, onlyPendingSync: true);
      if (!serverResponse.success) {
        return ApiResponse.error(
            'Failed to fetch server transactions: ${serverResponse.error}');
      }

      final serverTransactions = serverResponse.data!;
      debugPrint(
          '📥 Retrieved ${serverTransactions.length} transactions from server');

      // Step 3: Return sync result with server data
      final syncResult = TransactionSyncResult(
        serverTransactions: serverTransactions,
        syncedCount: serverTransactions.length,
        conflictsCount: 0,
        errorsCount: 0,
      );

      debugPrint('✅ Bidirectional sync completed');
      return ApiResponse.success(syncResult);
    } catch (e) {
      debugPrint('❌ Bidirectional sync failed: $e');
      return ApiResponse.error('Sync failed: $e');
    }
  }

  /// Push local transaction to server
  /// Uses upsert pattern - always POST, server handles create or update
  Future<ApiResponse<Transaction>> pushTransactionToServer(
      Transaction transaction,
      {Map<String, dynamic>? syncMetadata}) async {
    debugPrint('📤 Pushing transaction to server: ${transaction.description}');

    // Always use createTransaction - the API controller handles upsert logic
    // This avoids double API calls (GET then POST/PUT)
    debugPrint('➕ Sending transaction to API (upsert): ${transaction.id}');
    return await createTransaction(transaction, syncMetadata: syncMetadata);
  }

  /// Pull transaction changes from server
  /// GET /api/transactions/{id}
  Future<ApiResponse<Transaction>> pullTransactionFromServer(
      String transactionId) async {
    debugPrint('📥 Pulling transaction from server: $transactionId');
    return await getTransaction(transactionId);
  }

  /// Bulk update transaction sync status
  /// POST /api/transactions/bulk-sync
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncTransactions({
    required List<String> transactionIds,
    required String operation, // mark_dirty, mark_synced, force_sync
  }) async {
    final response = await _api.post('/transactions/bulk-sync', body: {
      'transaction_ids': transactionIds,
      'operation': operation,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint(
            '📊 Bulk sync completed for ${transactionIds.length} transactions');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing bulk sync response: $e');
        return ApiResponse.error('Failed to parse bulk sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to perform bulk sync');
  }
}

// =============================================================================
// SUPPORTING DATA CLASSES
// =============================================================================

/// Transaction sync status information
class TransactionSyncStatus {
  final List<TransactionSyncInfo> transactions;
  final Map<String, int> stats;
  final DateTime timestamp;

  TransactionSyncStatus({
    required this.transactions,
    required this.stats,
    required this.timestamp,
  });

  factory TransactionSyncStatus.fromMap(Map<String, dynamic> map) {
    return TransactionSyncStatus(
      transactions: (map['data'] as List)
          .map((item) => TransactionSyncInfo.fromMap(item))
          .toList(),
      stats: Map<String, int>.from(map['stats']),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

/// Individual transaction sync information
class TransactionSyncInfo {
  final String id;
  final String type;
  final double amount;
  final String currency;
  final String syncStatus;
  final bool isDirty;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final DateTime updatedAt;

  TransactionSyncInfo({
    required this.id,
    required this.type,
    required this.amount,
    required this.currency,
    required this.syncStatus,
    required this.isDirty,
    required this.syncVersion,
    this.lastSyncedAt,
    required this.updatedAt,
  });

  factory TransactionSyncInfo.fromMap(Map<String, dynamic> map) {
    return TransactionSyncInfo(
      id: map['id'],
      type: map['type'],
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'],
      syncStatus: map['sync_status'],
      isDirty: map['is_dirty'] == 1,
      syncVersion: map['sync_version'],
      lastSyncedAt: map['last_synced_at'] != null
          ? DateTime.parse(map['last_synced_at'])
          : null,
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Transaction conflict information
class TransactionConflict {
  final String id;
  final String type;
  final double amount;
  final Map<String, dynamic> conflictData;
  final DateTime updatedAt;

  TransactionConflict({
    required this.id,
    required this.type,
    required this.amount,
    required this.conflictData,
    required this.updatedAt,
  });

  factory TransactionConflict.fromMap(Map<String, dynamic> map) {
    return TransactionConflict(
      id: map['id'],
      type: map['type'],
      amount: (map['amount'] as num).toDouble(),
      conflictData: map['conflict_data'],
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Transaction sync result information
class TransactionSyncResult {
  final List<Transaction> serverTransactions;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  TransactionSyncResult({
    required this.serverTransactions,
    required this.syncedCount,
    required this.conflictsCount,
    required this.errorsCount,
  });

  bool get hasConflicts => conflictsCount > 0;
  bool get hasErrors => errorsCount > 0;
  bool get isSuccessful => errorsCount == 0;
}

/// Conflict resolution strategies (imported from sync_models.dart)
enum ConflictResolution {
  serverWins,
  clientWins,
  manualMerge,
  skipSync,
}