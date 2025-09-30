import 'dart:async';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/schedule.dart';
import '../services/database_service.dart';
import '../api/schedule_api_service.dart';

/// Sync service specifically for Schedule entities
/// Extends BaseSyncService to match the exact DocumentSync Service pattern
class ScheduleSyncService extends BaseSyncService<Schedule> {
  static final ScheduleSyncService _instance = ScheduleSyncService._internal();
  factory ScheduleSyncService() => _instance;
  ScheduleSyncService._internal();

  static ScheduleSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final ScheduleApiService _scheduleApi = ScheduleApiService.instance;

  @override
  String get entityType => 'schedule';

  @override
  String get tableName => 'schedules';

  @override
  String generateLocalId() {
    return 'schedule_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Schedule schedule) {
    return schedule.toMap();
  }

  @override
  Schedule entityFromMap(Map<String, dynamic> map) {
    return Schedule.fromMap(map);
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

  /// Get schedule by ID directly from database
  Future<Schedule?> getScheduleById(String scheduleId) async {
    final db = await _database.database;
    final maps = await db.query(
      'schedules',
      where: 'id = ?',
      whereArgs: [scheduleId],
    );
    return maps.isNotEmpty ? Schedule.fromMap(maps.first) : null;
  }

  /// Create schedule with sync support (following document pattern exactly)
  Future<String> createScheduleWithSync(Schedule schedule) async {
    debugPrint('🔄 [SCHEDULE] Creating schedule with sync: ${schedule.title}');

    try {
      final now = DateTime.now();
      final scheduleWithSync = schedule.copyWith(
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
        entityToMap(scheduleWithSync),
        syncMetadata,
      );

      // Save to local database
      final db = await database.database;
      await db.insert(tableName, data);

      // Mark as dirty with reason
      await markDirty(schedule.id, 'New schedule created');

      // Add to sync queue
      await addToSyncQueue(schedule.id, 'create',
          data: entityToMap(scheduleWithSync));

      debugPrint('✅ [SCHEDULE] Created schedule with sync: ${schedule.id}');
      return schedule.id;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to create schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update schedule with sync support (following document pattern exactly)
  Future<void> updateScheduleWithSync(Schedule schedule) async {
    debugPrint('🔄 [SCHEDULE] Updating schedule with sync: ${schedule.title}');

    try {
      final now = DateTime.now();
      final updatedSchedule = schedule.copyWith(updatedAt: now);

      // Update locally first
      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(updatedSchedule),
        where: 'id = ?',
        whereArgs: [schedule.id],
      );

      // Mark as dirty with reason (THIS IS THE KEY METHOD THAT WAS MISSING!)
      await markDirty(schedule.id, 'Schedule updated');

      // Add to sync queue
      await addToSyncQueue(schedule.id, 'update',
          data: entityToMap(updatedSchedule));

      debugPrint('✅ [SCHEDULE] Updated schedule with sync: ${schedule.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to update schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete schedule with sync support (following document pattern exactly)
  Future<void> deleteScheduleWithSync(String scheduleId) async {
    debugPrint('🔄 [SCHEDULE] Deleting schedule with sync: $scheduleId');

    try {
      // Get schedule first
      final schedule = await getScheduleById(scheduleId);
      if (schedule == null) {
        debugPrint(
            '⚠️ [SCHEDULE] Schedule not found for deletion: $scheduleId');
        return;
      }

      // Soft delete - update status to cancelled
      final cancelledSchedule = schedule.copyWith(
        status: ScheduleStatus.cancelled,
        updatedAt: DateTime.now(),
      );

      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(cancelledSchedule),
        where: 'id = ?',
        whereArgs: [scheduleId],
      );

      // Mark as dirty with reason
      await markDirty(scheduleId, 'Schedule deleted');

      debugPrint('✅ [SCHEDULE] Marked schedule for deletion: $scheduleId');
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to delete schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get schedules with sync status information (like document service)
  Future<List<Map<String, dynamic>>> getSchedulesWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 [SCHEDULE] Getting schedules with sync status for teacher $teacherId');

    try {
      final db = await database.database;

      final results = await db.rawQuery('''
        SELECT id, title, type, status, start_time, end_time,
               sync_status, is_dirty, sync_version, last_synced_at,
               server_id, conflict_data, last_error, retry_count,
               created_at, updated_at
        FROM schedules
        WHERE teacher_id = ?
        ORDER BY updated_at DESC
      ''', [teacherId]);

      debugPrint(
          '📊 [SCHEDULE] Found ${results.length} schedules with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to get schedules with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending schedules for a teacher (like document service)
  Future<Map<String, SyncResult>> syncAllPendingSchedules() async {
    debugPrint('🔄 [SCHEDULE] Starting bulk sync of all pending schedules');

    try {
      final results = <String, SyncResult>{};

      // Get all pending schedules
      final db = await database.database;
      final pendingSchedules = await db.query(
        tableName,
        where: 'sync_status = ? OR is_dirty = 1',
        whereArgs: [SyncStatus.pending.name],
      );

      debugPrint(
          '📊 [SCHEDULE] Found ${pendingSchedules.length} pending schedules to sync');

      for (final scheduleData in pendingSchedules) {
        final scheduleId = scheduleData['id'] as String;
        try {
          final result = await syncScheduleToServer(scheduleId);
          results[scheduleId] = result;
        } catch (e) {
          results[scheduleId] = SyncResult.error('Sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all schedules for a teacher (like document service)
  Future<Map<String, SyncResult>> forceSyncTeacherSchedules(
      String teacherId) async {
    debugPrint(
        '🔄 [SCHEDULE] Force syncing all schedules for teacher $teacherId');

    try {
      final results = <String, SyncResult>{};

      // Get all schedules for teacher
      final db = await database.database;
      final allSchedules = await db.query(
        tableName,
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      debugPrint(
          '📊 [SCHEDULE] Force syncing ${allSchedules.length} schedules');

      // Mark all as dirty and sync
      for (final scheduleData in allSchedules) {
        final scheduleId = scheduleData['id'] as String;
        try {
          await markDirty(scheduleId, 'Force sync requested');
          final result = await syncScheduleToServer(scheduleId);
          results[scheduleId] = result;
        } catch (e) {
          results[scheduleId] = SyncResult.error('Force sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a single schedule to server (like document service)
  Future<SyncResult> syncScheduleToServer(String scheduleId) async {
    debugPrint('🔄 [SCHEDULE] Starting sync to server: $scheduleId');

    try {
      // Update status to syncing
      await updateSyncStatus(scheduleId, SyncStatus.syncing);

      // Get schedule data
      final schedule = await getScheduleById(scheduleId);
      if (schedule == null) {
        throw Exception('Schedule not found locally: $scheduleId');
      }

      // Generate hash for current data
      final scheduleMap = entityToMap(schedule);
      final currentHash = generateHash(scheduleMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [scheduleId],
      );

      // Make real API call to push schedule to server
      final serverResponse = await _scheduleApi.pushScheduleToServer(schedule);

      if (serverResponse.success) {
        // Sync successful - LOCAL DATA WINS! Don't replace with server data
        debugPrint('✅ [SCHEDULE] Server accepted local changes: $scheduleId');

        // Only update sync metadata, keep local content unchanged
        await updateSyncStatus(
          scheduleId,
          SyncStatus.synced,
        );

        debugPrint('✅ [SCHEDULE] Successfully synced to server: $scheduleId');
        return SyncResult.success(serverData: scheduleMap);
      } else {
        // Error occurred
        await updateSyncStatus(
          scheduleId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        debugPrint(
            '❌ [SCHEDULE] Server sync failed: $scheduleId - ${serverResponse.error}');
        return SyncResult.error(serverResponse.error ?? 'Unknown server error');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Sync to server failed: $scheduleId - $e');
      debugPrint('Stack trace: $stackTrace');

      // Update error status
      await updateSyncStatus(
        scheduleId,
        SyncStatus.error,
        error: e.toString(),
      );

      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Sync a single schedule from server (like document service)
  Future<SyncResult> syncScheduleFromServer(String scheduleId,
      {String? serverId}) async {
    debugPrint('📥 [SCHEDULE] Starting sync from server: $scheduleId');

    try {
      // Get schedule from server using real API call
      final serverResponse =
          await _scheduleApi.pullScheduleFromServer(scheduleId);

      if (serverResponse.success && serverResponse.data != null) {
        final serverData = serverResponse.data!.toMap();

        // Convert server data to schedule
        final serverSchedule = entityFromMap(serverData);

        // Get local schedule if exists
        final localSchedule = await getScheduleById(scheduleId);

        if (localSchedule == null) {
          // New schedule from server - insert locally
          final syncMetadata = SyncMetadata(
            syncStatus: SyncStatus.synced,
            lastModified: DateTime.now(),
            isDirty: false,
            serverId: serverId,
          );

          final data = updateMapWithSyncMetadata(
            entityToMap(serverSchedule),
            syncMetadata,
          );

          final db = await database.database;
          await db.insert(tableName, data);

          debugPrint(
              '✅ [SCHEDULE] Inserted new schedule from server: $scheduleId');
          return SyncResult.success(serverData: serverData);
        } else {
          // Update existing schedule
          final db = await database.database;
          await db.update(
            tableName,
            entityToMap(serverSchedule),
            where: 'id = ?',
            whereArgs: [scheduleId],
          );

          await updateSyncStatus(
            scheduleId,
            SyncStatus.synced,
            serverId: serverId,
          );

          debugPrint('✅ [SCHEDULE] Updated schedule from server: $scheduleId');
          return SyncResult.success(serverData: serverData);
        }
      } else {
        debugPrint(
            '❌ [SCHEDULE] Server sync failed: $scheduleId - ${serverResponse.error}');
        return SyncResult.error(
            serverResponse.error ?? 'Failed to fetch from server');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Sync from server failed: $scheduleId - $e');
      debugPrint('Stack trace: $stackTrace');
      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Get sync statistics (like document service)
  @override
  Future<Map<String, int>> getSyncStats() async {
    debugPrint('📊 [SCHEDULE] Getting sync statistics');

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

      debugPrint('📊 [SCHEDULE] Sync stats: $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get schedules that have conflicts (like document service)
  @override
  Future<List<Map<String, dynamic>>> getConflictedEntities() async {
    debugPrint('⚠️ [SCHEDULE] Getting schedules with conflicts');

    try {
      final db = await database.database;

      final results = await db.query(
        tableName,
        where: 'sync_status = ?',
        whereArgs: [SyncStatus.conflict.name],
        orderBy: 'updated_at DESC',
      );

      debugPrint(
          '⚠️ [SCHEDULE] Found ${results.length} schedules with conflicts');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [SCHEDULE] Failed to get conflicted schedules - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }
}
