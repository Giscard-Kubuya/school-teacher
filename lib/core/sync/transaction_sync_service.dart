import 'dart:async';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/finance.dart';
import '../services/database_service.dart';
import '../api/transaction_api_service.dart';

/// Sync service specifically for Transaction entities
/// Extends BaseSyncService to match the Course/Document sync pattern
class TransactionSyncService extends BaseSyncService<Transaction> {
  static final TransactionSyncService _instance =
      TransactionSyncService._internal();
  factory TransactionSyncService() => _instance;
  TransactionSyncService._internal();

  static TransactionSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final TransactionApiService _transactionApi = TransactionApiService.instance;

  @override
  String get entityType => 'transaction';

  @override
  String get tableName => 'finance_transactions';

  @override
  String generateLocalId() {
    return 'transaction_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Transaction transaction) {
    return transaction.toMap();
  }

  @override
  Transaction entityFromMap(Map<String, dynamic> map) {
    return Transaction.fromMap(map);
  }

  @override
  SyncMetadata getSyncMetadata(Map<String, dynamic> map) {
    return SyncMetadata.fromMap(map);
  }

  @override
  Map<String, dynamic> updateMapWithSyncMetadata(
    Map<String, dynamic> map,
    SyncMetadata syncMetadata,
  ) {
    final updated = Map<String, dynamic>.from(map);
    updated.addAll(syncMetadata.toMap());
    return updated;
  }

  /// Get transaction by ID directly from database
  Future<Transaction?> getTransactionById(String transactionId) async {
    final db = await _database.database;
    final maps = await db.query(
      tableName,
      where: 'id = ?',
      whereArgs: [transactionId],
    );
    return maps.isNotEmpty ? Transaction.fromMap(maps.first) : null;
  }

  /// Create transaction with sync support (following course/document pattern)
  Future<String> createTransactionWithSync(Transaction transaction) async {
    debugPrint(
        '🔄 [TRANSACTION] Creating transaction with sync: ${transaction.description}');

    try {
      final now = DateTime.now();
      final transactionWithSync = transaction.copyWith(
        createdAt: now,
        updatedAt: now,
      );

      // Create with sync metadata
      final syncMetadata = SyncMetadata(
        syncStatus: SyncStatus.pending,
        lastModified: now,
        isDirty: true,
        syncVersion: 1,
      );

      final data = updateMapWithSyncMetadata(
        entityToMap(transactionWithSync),
        syncMetadata,
      );

      // Save to local database
      final db = await database.database;
      await db.insert(tableName, data);

      // Mark as dirty with reason
      await markDirty(transaction.id, 'New transaction created');

      // Add to sync queue
      await addToSyncQueue(transaction.id, 'create',
          data: entityToMap(transactionWithSync));

      debugPrint(
          '✅ [TRANSACTION] Created transaction with sync: ${transaction.id}');
      return transaction.id;
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed to create transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update transaction with sync support (following course/document pattern)
  Future<void> updateTransactionWithSync(Transaction transaction) async {
    debugPrint(
        '🔄 [TRANSACTION] Updating transaction with sync: ${transaction.description}');

    try {
      final now = DateTime.now();
      final updatedTransaction = transaction.copyWith(updatedAt: now);

      // Update locally first
      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(updatedTransaction),
        where: 'id = ?',
        whereArgs: [transaction.id],
      );

      // Mark as dirty with reason
      await markDirty(transaction.id, 'Transaction updated');

      // Add to sync queue
      await addToSyncQueue(transaction.id, 'update',
          data: entityToMap(updatedTransaction));

      debugPrint(
          '✅ [TRANSACTION] Updated transaction with sync: ${transaction.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed to update transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete transaction with sync support (following course/document pattern)
  Future<void> deleteTransactionWithSync(String transactionId) async {
    debugPrint('🔄 [TRANSACTION] Deleting transaction with sync: $transactionId');

    try {
      // Get transaction first
      final transaction = await getTransactionById(transactionId);
      if (transaction == null) {
        debugPrint(
            '⚠️ [TRANSACTION] Transaction not found for deletion: $transactionId');
        return;
      }

      // Soft delete - mark as cancelled
      final deletedTransaction = transaction.copyWith(
        status: TransactionStatus.cancelled,
        updatedAt: DateTime.now(),
      );

      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(deletedTransaction),
        where: 'id = ?',
        whereArgs: [transactionId],
      );

      // Mark as dirty with reason
      await markDirty(transactionId, 'Transaction deleted');

      debugPrint(
          '✅ [TRANSACTION] Marked transaction for deletion: $transactionId');
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed to delete transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get transactions with sync status information (like course/document service)
  Future<List<Map<String, dynamic>>> getTransactionsWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 [TRANSACTION] Getting transactions with sync status for teacher $teacherId');

    try {
      final db = await database.database;

      final results = await db.rawQuery('''
        SELECT id, teacher_id, type, amount, currency, description,
               status, payment_method, created_at, completed_at,
               sync_status, is_dirty, sync_version, last_synced_at,
               server_id, conflict_data, last_error, retry_count,
               updated_at
        FROM $tableName
        WHERE teacher_id = ?
        ORDER BY updated_at DESC
      ''', [teacherId]);

      debugPrint(
          '📊 [TRANSACTION] Found ${results.length} transactions with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ [TRANSACTION] Failed to get transactions with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending transactions for a teacher (like course/document service)
  Future<Map<String, SyncResult>> syncAllPendingTransactions() async {
    debugPrint('🔄 [TRANSACTION] Starting bulk sync of all pending transactions');

    try {
      final results = <String, SyncResult>{};

      // Get all pending transactions
      final db = await database.database;
      final pendingTransactions = await db.query(
        tableName,
        where: 'sync_status = ? OR is_dirty = 1',
        whereArgs: [SyncStatus.pending.name],
      );

      debugPrint(
          '📊 [TRANSACTION] Found ${pendingTransactions.length} pending transactions to sync');

      for (final transactionData in pendingTransactions) {
        final transactionId = transactionData['id'] as String;
        try {
          final result = await syncTransactionToServer(transactionId);
          results[transactionId] = result;
        } catch (e) {
          results[transactionId] = SyncResult.error('Sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all transactions for a teacher (like course/document service)
  Future<Map<String, SyncResult>> forceSyncTeacherTransactions(
      String teacherId) async {
    debugPrint(
        '🔄 [TRANSACTION] Force syncing all transactions for teacher $teacherId');

    try {
      final results = <String, SyncResult>{};

      // Get all transactions for teacher
      final db = await database.database;
      final allTransactions = await db.query(
        tableName,
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      debugPrint(
          '📊 [TRANSACTION] Force syncing ${allTransactions.length} transactions');

      // Mark all as dirty and sync
      for (final transactionData in allTransactions) {
        final transactionId = transactionData['id'] as String;
        try {
          await markDirty(transactionId, 'Force sync requested');
          final result = await syncTransactionToServer(transactionId);
          results[transactionId] = result;
        } catch (e) {
          results[transactionId] = SyncResult.error('Force sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ [TRANSACTION] Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a single transaction to server (like course/document service)
  Future<SyncResult> syncTransactionToServer(String transactionId) async {
    debugPrint('🔄 [TRANSACTION] Starting sync to server: $transactionId');

    try {
      // Update status to syncing
      await updateSyncStatus(transactionId, SyncStatus.syncing);

      // Get transaction data
      final transaction = await getTransactionById(transactionId);
      if (transaction == null) {
        throw Exception('Transaction not found locally: $transactionId');
      }

      // Generate hash for current data
      final transactionMap = entityToMap(transaction);
      final currentHash = generateHash(transactionMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [transactionId],
      );

      // Make real API call to push transaction to server
      final serverResponse =
          await _transactionApi.pushTransactionToServer(transaction);

      if (serverResponse.success) {
        // Sync successful - LOCAL DATA WINS! Don't replace with server data
        debugPrint(
            '✅ [TRANSACTION] Server accepted local changes: $transactionId');

        // Update sync metadata - mark as synced and clean
        await updateSyncStatus(
          transactionId,
          SyncStatus.synced,
        );

        // Also mark as not dirty
        await db.update(
          tableName,
          {'is_dirty': 0},
          where: 'id = ?',
          whereArgs: [transactionId],
        );

        debugPrint(
            '✅ [TRANSACTION] Successfully synced to server: $transactionId');
        return SyncResult.success(serverData: transactionMap);
      } else {
        // Error occurred
        await updateSyncStatus(
          transactionId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        debugPrint(
            '❌ [TRANSACTION] Server sync failed: $transactionId - ${serverResponse.error}');
        return SyncResult.error(
            serverResponse.error ?? 'Unknown server error');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Sync to server failed: $transactionId - $e');
      debugPrint('Stack trace: $stackTrace');

      // Update error status
      await updateSyncStatus(
        transactionId,
        SyncStatus.error,
        error: e.toString(),
      );

      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Sync a single transaction from server (like course/document service)
  Future<SyncResult> syncTransactionFromServer(String transactionId,
      {String? serverId}) async {
    debugPrint('📥 [TRANSACTION] Starting sync from server: $transactionId');

    try {
      // Pull from server
      final serverResponse =
          await _transactionApi.pullTransactionFromServer(transactionId);

      if (serverResponse.success && serverResponse.data != null) {
        final serverTransaction = serverResponse.data!;

        // Get local transaction if exists
        final localTransaction = await getTransactionById(transactionId);

        if (localTransaction == null) {
          // New transaction from server - insert locally
          final syncMetadata = SyncMetadata(
            syncStatus: SyncStatus.synced,
            lastModified: DateTime.now(),
            isDirty: false,
            serverId: serverId,
          );

          final data = updateMapWithSyncMetadata(
            entityToMap(serverTransaction),
            syncMetadata,
          );

          final db = await database.database;
          await db.insert(tableName, data);

          debugPrint(
              '✅ [TRANSACTION] Inserted new transaction from server: $transactionId');
          return SyncResult.success(serverData: entityToMap(serverTransaction));
        } else {
          // Update existing transaction
          final db = await database.database;
          await db.update(
            tableName,
            entityToMap(serverTransaction),
            where: 'id = ?',
            whereArgs: [transactionId],
          );

          await updateSyncStatus(
            transactionId,
            SyncStatus.synced,
            serverId: serverId,
          );

          debugPrint(
              '✅ [TRANSACTION] Updated transaction from server: $transactionId');
          return SyncResult.success(serverData: entityToMap(serverTransaction));
        }
      } else {
        debugPrint(
            '❌ [TRANSACTION] Server sync failed: $transactionId - ${serverResponse.error}');
        return SyncResult.error(
            serverResponse.error ?? 'Failed to fetch from server');
      }
    } catch (e, stackTrace) {
      debugPrint(
          '❌ [TRANSACTION] Sync from server failed: $transactionId - $e');
      debugPrint('Stack trace: $stackTrace');
      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Get sync statistics (like course/document service)
  @override
  Future<Map<String, int>> getSyncStats() async {
    debugPrint('📊 [TRANSACTION] Getting sync statistics');

    try {
      final db = await database.database;

      final totalResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      final pendingResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ? OR is_dirty = 1',
          [SyncStatus.pending.name]);
      final syncedResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ? AND is_dirty = 0',
          [SyncStatus.synced.name]);
      final conflictResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
          [SyncStatus.conflict.name]);
      final errorResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
          [SyncStatus.error.name]);

      final stats = {
        'total': totalResult.first['count'] as int,
        'pending': pendingResult.first['count'] as int,
        'synced': syncedResult.first['count'] as int,
        'conflicts': conflictResult.first['count'] as int,
        'errors': errorResult.first['count'] as int,
      };

      debugPrint('📊 [TRANSACTION] Sync stats: $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get transactions that have conflicts (like course/document service)
  @override
  Future<List<Map<String, dynamic>>> getConflictedEntities() async {
    debugPrint('⚠️ [TRANSACTION] Getting transactions with conflicts');

    try {
      final db = await database.database;

      final results = await db.query(
        tableName,
        where: 'sync_status = ?',
        whereArgs: [SyncStatus.conflict.name],
        orderBy: 'updated_at DESC',
      );

      debugPrint(
          '⚠️ [TRANSACTION] Found ${results.length} transactions with conflicts');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [TRANSACTION] Failed to get conflicted transactions - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }
}