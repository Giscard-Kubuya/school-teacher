import 'dart:async';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/assignment.dart';
import '../services/database_service.dart';
import '../api/assignment_api_service.dart';

/// Sync service specifically for Assignment entities
/// Extends BaseSyncService to match the exact Course/Document Sync Service pattern
class AssignmentSyncService extends BaseSyncService<Assignment> {
  static final AssignmentSyncService _instance =
      AssignmentSyncService._internal();
  factory AssignmentSyncService() => _instance;
  AssignmentSyncService._internal();

  static AssignmentSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final AssignmentApiService _assignmentApi = AssignmentApiService.instance;

  @override
  String get entityType => 'assignment';

  @override
  String get tableName => 'assignments';

  @override
  String generateLocalId() {
    return 'assignment_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Assignment assignment) {
    return assignment.toMap();
  }

  @override
  Assignment entityFromMap(Map<String, dynamic> map) {
    return Assignment.fromMap(map);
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

  /// Get assignment by ID directly from database
  Future<Assignment?> getAssignmentById(String assignmentId) async {
    final db = await _database.database;
    final maps = await db.query(
      'assignments',
      where: 'id = ?',
      whereArgs: [assignmentId],
    );
    return maps.isNotEmpty ? Assignment.fromMap(maps.first) : null;
  }

  /// Create assignment with sync support (following course/document pattern exactly)
  Future<String> createAssignmentWithSync(Assignment assignment) async {
    debugPrint(
        '🔄 [ASSIGNMENT] Creating assignment with sync: ${assignment.title}');

    try {
      final now = DateTime.now();
      final assignmentWithSync = assignment.copyWith(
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
        entityToMap(assignmentWithSync),
        syncMetadata,
      );

      // Save to local database
      final db = await database.database;
      await db.insert(tableName, data);

      // Mark as dirty with reason
      await markDirty(assignment.id, 'New assignment created');

      // Add to sync queue
      await addToSyncQueue(assignment.id, 'create',
          data: entityToMap(assignmentWithSync));

      debugPrint(
          '✅ [ASSIGNMENT] Created assignment with sync: ${assignment.id}');
      return assignment.id;
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed to create assignment with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update assignment with sync support (following course/document pattern exactly)
  Future<void> updateAssignmentWithSync(Assignment assignment) async {
    debugPrint(
        '🔄 [ASSIGNMENT] Updating assignment with sync: ${assignment.title}');

    try {
      final now = DateTime.now();
      final updatedAssignment = assignment.copyWith(updatedAt: now);

      // Update locally first
      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(updatedAssignment),
        where: 'id = ?',
        whereArgs: [assignment.id],
      );

      // Mark as dirty with reason (THIS IS THE KEY METHOD THAT WAS MISSING!)
      await markDirty(assignment.id, 'Assignment updated');

      // Add to sync queue
      await addToSyncQueue(assignment.id, 'update',
          data: entityToMap(updatedAssignment));

      debugPrint(
          '✅ [ASSIGNMENT] Updated assignment with sync: ${assignment.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed to update assignment with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete assignment with sync support (following course/document pattern exactly)
  Future<void> deleteAssignmentWithSync(String assignmentId) async {
    debugPrint('🔄 [ASSIGNMENT] Deleting assignment with sync: $assignmentId');

    try {
      // Get assignment first
      final assignment = await getAssignmentById(assignmentId);
      if (assignment == null) {
        debugPrint(
            '⚠️ [ASSIGNMENT] Assignment not found for deletion: $assignmentId');
        return;
      }

      // Soft delete - update status to archived
      final archivedAssignment = assignment.copyWith(
        status: AssignmentStatus.archived,
        updatedAt: DateTime.now(),
      );

      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(archivedAssignment),
        where: 'id = ?',
        whereArgs: [assignmentId],
      );

      // Mark as dirty with reason
      await markDirty(assignmentId, 'Assignment deleted');

      debugPrint(
          '✅ [ASSIGNMENT] Marked assignment for deletion: $assignmentId');
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed to delete assignment with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get assignments with sync status information (like course/document service)
  Future<List<Map<String, dynamic>>> getAssignmentsWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 [ASSIGNMENT] Getting assignments with sync status for teacher $teacherId');

    try {
      final db = await database.database;

      final results = await db.rawQuery('''
        SELECT id, title, type, status, due_date, course_id,
               sync_status, is_dirty, sync_version, last_synced_at,
               server_id, conflict_data, last_error, retry_count,
               created_at, updated_at
        FROM assignments
        WHERE teacher_id = ?
        ORDER BY updated_at DESC
      ''', [teacherId]);

      debugPrint(
          '📊 [ASSIGNMENT] Found ${results.length} assignments with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ [ASSIGNMENT] Failed to get assignments with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending assignments for a teacher (like course/document service)
  Future<Map<String, SyncResult>> syncAllPendingAssignments() async {
    debugPrint('🔄 [ASSIGNMENT] Starting bulk sync of all pending assignments');

    try {
      final results = <String, SyncResult>{};

      // Get all pending assignments
      final db = await database.database;
      final pendingAssignments = await db.query(
        tableName,
        where: 'sync_status = ? OR is_dirty = 1',
        whereArgs: [SyncStatus.pending.name],
      );

      debugPrint(
          '📊 [ASSIGNMENT] Found ${pendingAssignments.length} pending assignments to sync');

      for (final assignmentData in pendingAssignments) {
        final assignmentId = assignmentData['id'] as String;
        try {
          final result = await syncAssignmentToServer(assignmentId);
          results[assignmentId] = result;
        } catch (e) {
          results[assignmentId] = SyncResult.error('Sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all assignments for a teacher (like course/document service)
  Future<Map<String, SyncResult>> forceSyncTeacherAssignments(
      String teacherId) async {
    debugPrint(
        '🔄 [ASSIGNMENT] Force syncing all assignments for teacher $teacherId');

    try {
      final results = <String, SyncResult>{};

      // Get all assignments for teacher
      final db = await database.database;
      final allAssignments = await db.query(
        tableName,
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      debugPrint(
          '📊 [ASSIGNMENT] Force syncing ${allAssignments.length} assignments');

      // Mark all as dirty and sync
      for (final assignmentData in allAssignments) {
        final assignmentId = assignmentData['id'] as String;
        try {
          await markDirty(assignmentId, 'Force sync requested');
          final result = await syncAssignmentToServer(assignmentId);
          results[assignmentId] = result;
        } catch (e) {
          results[assignmentId] = SyncResult.error('Force sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ [ASSIGNMENT] Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a single assignment to server (like course/document service)
  Future<SyncResult> syncAssignmentToServer(String assignmentId) async {
    debugPrint('🔄 [ASSIGNMENT] Starting sync to server: $assignmentId');

    try {
      // Update status to syncing
      await updateSyncStatus(assignmentId, SyncStatus.syncing);

      // Get assignment data
      final assignment = await getAssignmentById(assignmentId);
      if (assignment == null) {
        throw Exception('Assignment not found locally: $assignmentId');
      }

      // Generate hash for current data
      final assignmentMap = entityToMap(assignment);
      final currentHash = generateHash(assignmentMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [assignmentId],
      );

      // Make real API call to push assignment to server
      final serverResponse =
          await _assignmentApi.pushAssignmentToServer(assignment);

      if (serverResponse.success) {
        // Sync successful - LOCAL DATA WINS! Don't replace with server data
        debugPrint(
            '✅ [ASSIGNMENT] Server accepted local changes: $assignmentId');

        // Only update sync metadata, keep local content unchanged
        await updateSyncStatus(
          assignmentId,
          SyncStatus.synced,
        );

        debugPrint(
            '✅ [ASSIGNMENT] Successfully synced to server: $assignmentId');
        return SyncResult.success(serverData: assignmentMap);
      } else {
        // Error occurred
        await updateSyncStatus(
          assignmentId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        debugPrint(
            '❌ [ASSIGNMENT] Server sync failed: $assignmentId - ${serverResponse.error}');
        return SyncResult.error(serverResponse.error ?? 'Unknown server error');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Sync to server failed: $assignmentId - $e');
      debugPrint('Stack trace: $stackTrace');

      // Update error status
      await updateSyncStatus(
        assignmentId,
        SyncStatus.error,
        error: e.toString(),
      );

      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Sync a single assignment from server (like course/document service)
  Future<SyncResult> syncAssignmentFromServer(String assignmentId,
      {String? serverId}) async {
    debugPrint('📥 [ASSIGNMENT] Starting sync from server: $assignmentId');

    try {
      // TODO: Replace with actual API call
      final serverResponse =
          await _simulateServerSync({'id': assignmentId}, 'pull');

      if (serverResponse.success && serverResponse.serverData != null) {
        final serverData = serverResponse.serverData!;

        // Convert server data to assignment
        final serverAssignment = entityFromMap(serverData);

        // Get local assignment if exists
        final localAssignment = await getAssignmentById(assignmentId);

        if (localAssignment == null) {
          // New assignment from server - insert locally
          final syncMetadata = SyncMetadata(
            syncStatus: SyncStatus.synced,
            lastModified: DateTime.now(),
            isDirty: false,
            serverId: serverId,
          );

          final data = updateMapWithSyncMetadata(
            entityToMap(serverAssignment),
            syncMetadata,
          );

          final db = await database.database;
          await db.insert(tableName, data);

          debugPrint(
              '✅ [ASSIGNMENT] Inserted new assignment from server: $assignmentId');
          return SyncResult.success(serverData: serverData);
        } else {
          // Update existing assignment
          final db = await database.database;
          await db.update(
            tableName,
            entityToMap(serverAssignment),
            where: 'id = ?',
            whereArgs: [assignmentId],
          );

          await updateSyncStatus(
            assignmentId,
            SyncStatus.synced,
            serverId: serverId,
          );

          debugPrint(
              '✅ [ASSIGNMENT] Updated assignment from server: $assignmentId');
          return SyncResult.success(serverData: serverData);
        }
      } else {
        debugPrint(
            '❌ [ASSIGNMENT] Server sync failed: $assignmentId - ${serverResponse.error}');
        return SyncResult.error(
            serverResponse.error ?? 'Failed to fetch from server');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Sync from server failed: $assignmentId - $e');
      debugPrint('Stack trace: $stackTrace');
      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Get sync statistics (like course/document service)
  @override
  Future<Map<String, int>> getSyncStats() async {
    debugPrint('📊 [ASSIGNMENT] Getting sync statistics');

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

      debugPrint('📊 [ASSIGNMENT] Sync stats: $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get assignments that have conflicts (like course/document service)
  @override
  Future<List<Map<String, dynamic>>> getConflictedEntities() async {
    debugPrint('⚠️ [ASSIGNMENT] Getting assignments with conflicts');

    try {
      final db = await database.database;

      final results = await db.query(
        tableName,
        where: 'sync_status = ?',
        whereArgs: [SyncStatus.conflict.name],
        orderBy: 'updated_at DESC',
      );

      debugPrint(
          '⚠️ [ASSIGNMENT] Found ${results.length} assignments with conflicts');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [ASSIGNMENT] Failed to get conflicted assignments - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Simulate server sync (replace with actual API calls)
  Future<SyncResult> _simulateServerSync(
      Map<String, dynamic> data, String operation) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // For now, just return success
    // TODO: Replace with actual API integration
    return SyncResult.success(
        serverData: {'server_id': 'server_${data['id']}'});
  }
}
