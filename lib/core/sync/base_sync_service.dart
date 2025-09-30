import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'sync_models.dart';
import '../services/database_service.dart';

/// Base class for all sync services
abstract class BaseSyncService<T> {
  @protected
  final DatabaseService database = DatabaseService.instance;

  /// Entity type name (e.g., 'course', 'assignment')
  String get entityType;

  /// Table name in the database
  String get tableName;

  /// Generate a unique ID for new entities
  String generateLocalId();

  /// Convert entity to map for database storage
  Map<String, dynamic> entityToMap(T entity);

  /// Convert map to entity from database
  T entityFromMap(Map<String, dynamic> map);

  /// Get sync metadata from entity map
  SyncMetadata getSyncMetadata(Map<String, dynamic> map);

  /// Update entity map with sync metadata
  Map<String, dynamic> updateMapWithSyncMetadata(
    Map<String, dynamic> map,
    SyncMetadata syncMetadata,
  );

  /// Generate hash for entity data (excluding sync fields)
  String generateHash(Map<String, dynamic> data) {
    // Remove sync-specific fields for hash calculation
    final cleanData = Map<String, dynamic>.from(data);
    cleanData.removeWhere((key, value) =>
        key.startsWith('sync_') ||
        key == 'server_id' ||
        key == 'last_synced_at' ||
        key == 'conflict_data' ||
        key == 'is_dirty' ||
        key == 'retry_count' ||
        key == 'last_error');

    // Sort keys for consistent hashing
    final sortedKeys = cleanData.keys.toList()..sort();
    final sortedData = <String, dynamic>{};
    for (final key in sortedKeys) {
      sortedData[key] = cleanData[key];
    }

    final jsonString = json.encode(sortedData);
    final bytes = utf8.encode(jsonString);
    return sha256.convert(bytes).toString();
  }

  /// Mark entity as dirty (needs sync)
  Future<void> markDirty(String entityId, [String? reason]) async {
    debugPrint('🔄 [$entityType] Marking $entityId as dirty: $reason');

    final db = await database.database;
    final now = DateTime.now().toIso8601String();

    try {
      await db.update(
        tableName,
        {
          'is_dirty': 1,
          'sync_status': SyncStatus.pending.name,
          'updated_at': now,
          'retry_count': 0,
          'last_error': null,
        },
        where: 'id = ?',
        whereArgs: [entityId],
      );
    } catch (e) {
      if (e.toString().contains('no such column: retry_count')) {
        debugPrint('⚠️ [$entityType] $tableName table missing retry_count column, adding it...');
        try {
          await db.execute('ALTER TABLE $tableName ADD COLUMN retry_count INTEGER DEFAULT 0');
          debugPrint('✅ [$entityType] Added retry_count column to $tableName');
        } catch (addError) {
          debugPrint('⚠️ [$entityType] retry_count column might already exist: $addError');
        }
      }

      if (e.toString().contains('no such column: last_error')) {
        debugPrint('⚠️ [$entityType] $tableName table missing last_error column, adding it...');
        try {
          await db.execute('ALTER TABLE $tableName ADD COLUMN last_error TEXT');
          debugPrint('✅ [$entityType] Added last_error column to $tableName');
        } catch (addError) {
          debugPrint('⚠️ [$entityType] last_error column might already exist: $addError');
        }
      }

      // Retry the update without the problematic columns if they still don't exist
      try {
        await db.update(
          tableName,
          {
            'is_dirty': 1,
            'sync_status': SyncStatus.pending.name,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [entityId],
        );
        debugPrint('✅ [$entityType] Marked $entityId as dirty (basic version)');
      } catch (retryError) {
        debugPrint('❌ [$entityType] Failed to mark dirty even with basic version: $retryError');
        rethrow;
      }
    }
  }

  /// Get entities that need sync
  Future<List<Map<String, dynamic>>> getEntitiesNeedingSync() async {
    final db = await database.database;
    return await db.query(
      tableName,
      where: 'is_dirty = 1 AND sync_status != ?',
      whereArgs: [SyncStatus.syncing.name],
      orderBy: 'updated_at ASC',
    );
  }

  /// Get entities with conflicts
  Future<List<Map<String, dynamic>>> getConflictedEntities() async {
    final db = await database.database;
    return await db.query(
      tableName,
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.conflict.name],
      orderBy: 'updated_at ASC',
    );
  }

  /// Update sync status
  Future<void> updateSyncStatus(
    String entityId,
    SyncStatus status, {
    String? serverId,
    String? error,
    String? conflictData,
    int? syncVersion,
  }) async {
    final db = await database.database;
    final now = DateTime.now().toIso8601String();

    final updateData = <String, dynamic>{
      'sync_status': status.name,
      'updated_at': now,
    };

    if (status == SyncStatus.synced) {
      updateData['is_dirty'] = 0;
      updateData['last_synced_at'] = now;
      updateData['retry_count'] = 0;
      updateData['last_error'] = null;
      updateData['conflict_data'] = null;
    }

    // Note: server_id removed - using unified ID system (local ID = server ID)
    // if (serverId != null) {
    //   updateData['server_id'] = serverId;
    // }

    if (error != null) {
      updateData['last_error'] = error;
      // Increment retry count
      final current = await db.query(
        tableName,
        columns: ['retry_count'],
        where: 'id = ?',
        whereArgs: [entityId],
      );
      final currentRetryCount = (current.isNotEmpty)
          ? (current.first['retry_count'] as int? ?? 0)
          : 0;
      updateData['retry_count'] = currentRetryCount + 1;
    }

    if (conflictData != null) {
      updateData['conflict_data'] = conflictData;
    }

    if (syncVersion != null) {
      updateData['sync_version'] = syncVersion;
    }

    await db.update(
      tableName,
      updateData,
      where: 'id = ?',
      whereArgs: [entityId],
    );

    debugPrint('🔄 [$entityType] Updated sync status for $entityId: $status');
  }

  /// Add entity to sync queue for offline processing
  Future<void> addToSyncQueue(
    String entityId,
    String operation, {
    Map<String, dynamic>? data,
    int priority = 0,
  }) async {
    final db = await database.database;

    final queueItem = SyncQueueItem(
      id: '${entityType}_${entityId}_${operation}_${DateTime.now().millisecondsSinceEpoch}',
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      data: data ?? {},
      createdAt: DateTime.now(),
      priority: priority,
    );

    try {
      await db.insert('sync_queue', queueItem.toMap());
      debugPrint('📝 [$entityType] Added to sync queue: $operation for $entityId');
    } catch (e) {
      if (e.toString().contains('no column named last_error')) {
        debugPrint('⚠️ [$entityType] sync_queue table missing last_error column, adding it...');
        try {
          await db.execute('ALTER TABLE sync_queue ADD COLUMN last_error TEXT');
          debugPrint('✅ [$entityType] Added last_error column to sync_queue');
          // Retry the insert
          await db.insert('sync_queue', queueItem.toMap());
          debugPrint('📝 [$entityType] Added to sync queue: $operation for $entityId (after column fix)');
        } catch (retryError) {
          debugPrint('❌ [$entityType] Failed to add column or retry insert: $retryError');
          rethrow;
        }
      } else {
        debugPrint('❌ [$entityType] Failed to add to sync queue: $e');
        rethrow;
      }
    }
  }

  /// Get sync statistics
  Future<Map<String, int>> getSyncStats() async {
    final db = await database.database;

    final total = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
    final pending = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
      [SyncStatus.pending.name],
    );
    final synced = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
      [SyncStatus.synced.name],
    );
    final conflicts = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
      [SyncStatus.conflict.name],
    );
    final errors = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
      [SyncStatus.error.name],
    );

    return {
      'total': total.first['count'] as int,
      'pending': pending.first['count'] as int,
      'synced': synced.first['count'] as int,
      'conflicts': conflicts.first['count'] as int,
      'errors': errors.first['count'] as int,
    };
  }

  /// Reset sync status for testing
  @visibleForTesting
  Future<void> resetSyncStatus(String entityId) async {
    final db = await database.database;
    await db.update(
      tableName,
      {
        'sync_status': SyncStatus.pending.name,
        'is_dirty': 1,
        // Note: server_id removed - using unified ID system
        'last_synced_at': null,
        'conflict_data': null,
        'retry_count': 0,
        'last_error': null,
        'sync_version': 1,
      },
      where: 'id = ?',
      whereArgs: [entityId],
    );
  }

  /// Clean up old sync data
  Future<void> cleanupOldSyncData({int daysToKeep = 30}) async {
    final db = await database.database;
    final cutoffDate =
        DateTime.now().subtract(Duration(days: daysToKeep)).toIso8601String();

    // Clean up old sync queue items
    await db.delete(
      'sync_queue',
      where: 'entity_type = ? AND created_at < ?',
      whereArgs: [entityType, cutoffDate],
    );

    debugPrint(
        '🧹 [$entityType] Cleaned up old sync data older than $daysToKeep days');
  }
}
