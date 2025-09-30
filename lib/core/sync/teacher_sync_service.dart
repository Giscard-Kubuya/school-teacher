import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/teacher.dart';
import '../models/teacher_with_profile.dart';
import '../services/database_service.dart';
import '../services/profile_service.dart';
import '../api/teacher_api_service.dart';

/// Sync service specifically for Teacher entities
/// Mirrors the CourseSyncService pattern exactly
class TeacherSyncService extends BaseSyncService<Teacher> {
  static final TeacherSyncService _instance = TeacherSyncService._internal();
  factory TeacherSyncService() => _instance;
  TeacherSyncService._internal();

  static TeacherSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final ProfileService _profileService = ProfileService.instance;
  final TeacherApiService _apiService = TeacherApiService.instance;

  @override
  String get entityType => 'teacher';

  /// Get teacher by ID directly from database
  Future<Teacher?> getTeacherById(String teacherId) async {
    final db = await _database.database;
    final maps = await db.query(
      'teachers',
      where: 'id = ?',
      whereArgs: [teacherId],
    );
    return maps.isNotEmpty ? Teacher.fromMap(maps.first) : null;
  }

  /// Get teacher with profile data - preferred for comprehensive sync
  Future<TeacherWithProfile?> getTeacherWithProfileById(String teacherId) async {
    return await _profileService.getTeacherWithProfile(teacherId);
  }

  /// Sync teacher with profile data to server
  Future<SyncResult> syncTeacherWithProfileToServer(String teacherId) async {
    debugPrint('🔄 [TEACHER+PROFILE] Starting comprehensive sync to server: $teacherId');

    try {
      // Update status to syncing
      await updateSyncStatus(teacherId, SyncStatus.syncing);

      // Get comprehensive teacher + profile data
      final teacherWithProfile = await getTeacherWithProfileById(teacherId);
      if (teacherWithProfile == null) {
        throw Exception('Teacher not found locally: $teacherId');
      }

      // Validate that teacher has a password hash for API sync
      if (teacherWithProfile.teacher.passwordHash == null || teacherWithProfile.teacher.passwordHash!.isEmpty) {
        throw Exception('Teacher password hash is required for sync but is missing: $teacherId');
      }

      // Generate hash for current combined data
      final combinedMap = teacherWithProfile.toApiMap();
      final currentHash = generateHash(combinedMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [teacherId],
      );

      // Push to server using actual API with combined teacher+profile data
      final teacherData = teacherWithProfile.teacher.copyWith(
        // Include any additional fields from profile if needed
        bio: teacherWithProfile.teacher.bio ?? teacherWithProfile.profile?.personalStatement,
      );

      final apiResponse = await _apiService.pushTeacherToServer(teacherData);

      if (apiResponse.success && apiResponse.data != null) {
        // Extract server ID from the returned teacher data
        final serverTeacher = apiResponse.data!;
        // In unified ID system, server and local use same ID
        final teacherIdForSync = serverTeacher.id;

        // Sync successful - update sync metadata manually
        final db = await database.database;
        await db.update(
          tableName,
          {
            'sync_status': SyncStatus.synced.name,
            'last_synced_at': DateTime.now().toIso8601String(),
            'is_dirty': 0,
            'sync_hash': currentHash,
            // No server_id field needed in unified ID system
            'sync_version': serverTeacher.syncVersion,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [teacherId],
        );

        debugPrint('✅ [TEACHER+PROFILE] Sync completed successfully: $teacherId (ID: $teacherIdForSync)');
        return SyncResult.success(serverData: serverTeacher.toApiMap());
      } else {
        throw Exception(apiResponse.error ?? 'Server sync failed');
      }
    } catch (e) {
      debugPrint('❌ [TEACHER+PROFILE] Sync failed: $teacherId - $e');

      // Update status to error
      await updateSyncStatus(
        teacherId,
        SyncStatus.error,
        error: e.toString(),
      );

      return SyncResult.error(e.toString());
    }
  }

  @override
  String get tableName => 'teachers';

  @override
  String generateLocalId() {
    return 'teacher_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Teacher teacher) {
    return teacher.toMap();
  }

  @override
  Teacher entityFromMap(Map<String, dynamic> map) {
    return Teacher.fromMap(map);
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

  /// Sync a single teacher to server
  Future<SyncResult> syncTeacherToServer(String teacherId) async {
    debugPrint('🔄 [TEACHER] Starting sync to server: $teacherId');

    try {
      // Update status to syncing
      await updateSyncStatus(teacherId, SyncStatus.syncing);

      // Get teacher data
      final teacher = await getTeacherById(teacherId);
      if (teacher == null) {
        throw Exception('Teacher not found locally: $teacherId');
      }

      // Validate that teacher has a password hash for API sync
      if (teacher.passwordHash == null || teacher.passwordHash!.isEmpty) {
        throw Exception('Teacher password hash is required for sync but is missing: $teacherId');
      }

      // Generate hash for current data
      final teacherMap = entityToMap(teacher);
      final currentHash = generateHash(teacherMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [teacherId],
      );

      // Push to server using actual API
      final apiResponse = await _apiService.pushTeacherToServer(teacher);

      if (apiResponse.success && apiResponse.data != null) {
        // Extract server ID from the returned teacher data
        final serverTeacher = apiResponse.data!;
        // In unified ID system, server and local use same ID
        final teacherIdForSync = serverTeacher.id;

        // Update local record with server ID
        final db = await database.database;
        await db.update(
          tableName,
          {
            // No server_id field needed in unified ID system
            'sync_status': SyncStatus.synced.name,
            'last_synced_at': DateTime.now().toIso8601String(),
            'is_dirty': 0,
            'sync_version': serverTeacher.syncVersion,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [teacherId],
        );

        debugPrint('✅ [TEACHER] Successfully synced to server: $teacherId (ID: $teacherIdForSync)');
        return SyncResult.success(serverData: serverTeacher.toApiMap());
      } else {
        // Check if it's a conflict (422 validation error)
        final error = apiResponse.error ?? 'Unknown API error';

        if (error.contains('already been taken') || error.contains('Validation failed')) {
          // This is a conflict - entity already exists on server
          debugPrint('⚠️ [TEACHER] Conflict detected: $teacherId - $error');

          // Mark as conflict and store conflict data
          await updateSyncStatus(
            teacherId,
            SyncStatus.conflict,
            conflictData: json.encode({
              'local': teacher.toApiMap(),
              'error': error,
              'timestamp': DateTime.now().toIso8601String(),
              'type': 'username_conflict'
            }),
          );

          return SyncResult.conflict(
            conflictData: error,
            suggestedResolution: ConflictResolution.manualMerge,
          );
        } else {
          // Regular error
          await updateSyncStatus(
            teacherId,
            SyncStatus.error,
            error: error,
          );

          debugPrint('❌ [TEACHER] Sync failed: $teacherId - $error');
          return SyncResult.error(error);
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [TEACHER] Sync exception: $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(teacherId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Sync teacher from server
  Future<SyncResult> syncTeacherFromServer(String teacherId) async {
    debugPrint('🔄 [TEACHER] Starting sync from server: $teacherId');

    try {
      // Pull from server using actual API
      final apiResponse = await _apiService.getTeacher(teacherId);

      if (apiResponse.success && apiResponse.data != null) {
        final serverTeacher = apiResponse.data!;
        final serverData = serverTeacher.toApiMap();
        final serverHash = generateHash(serverData);

        // Get current local data
        final db = await database.database;
        final localResult = await db.query(
          tableName,
          where: 'id = ?',
          whereArgs: [teacherId],
        );

        if (localResult.isNotEmpty) {
          final localData = localResult.first;
          final localHash = generateHash(localData);

          // Check for conflicts
          if (localHash != serverHash && (localData['is_dirty'] as int) == 1) {
            // Conflict: both local and server have changes
            debugPrint('⚠️ [TEACHER] Conflict detected during pull: $teacherId');

            await updateSyncStatus(
              teacherId,
              SyncStatus.conflict,
              conflictData: json.encode({
                'local': localData,
                'server': serverData,
                'timestamp': DateTime.now().toIso8601String(),
              }),
            );

            return SyncResult.conflict(
              conflictData: json.encode({'local': localData, 'server': serverData}),
              suggestedResolution: ConflictResolution.manualMerge,
              serverData: serverData,
            );
          }
        }

        // No conflict, update with server data
        await _updateTeacherWithServerData(teacherId, serverData);

        debugPrint('✅ [TEACHER] Successfully synced from server: $teacherId');
        return SyncResult.success(serverData: serverData);
      } else {
        final error = apiResponse.error ?? 'Failed to fetch from server';
        await updateSyncStatus(
          teacherId,
          SyncStatus.error,
          error: error,
        );

        return SyncResult.error(error);
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [TEACHER] Pull sync exception: $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(teacherId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Sync all pending teachers
  Future<Map<String, SyncResult>> syncAllPendingTeachers() async {
    debugPrint('🔄 [TEACHER] Starting bulk sync of pending teachers');

    final pendingTeachers = await getEntitiesNeedingSync();
    final results = <String, SyncResult>{};

    for (final teacherMap in pendingTeachers) {
      final teacherId = teacherMap['id'] as String;
      try {
        final result = await syncTeacherToServer(teacherId);
        results[teacherId] = result;

        // Add small delay between syncs to avoid overwhelming the server
        await Future.delayed(const Duration(milliseconds: 100));
      } catch (e) {
        results[teacherId] = SyncResult.error(e.toString());
      }
    }

    debugPrint('📊 [TEACHER] Bulk sync completed. Results: ${results.length}');
    return results;
  }

  /// Resolve conflict for a teacher
  Future<SyncResult> resolveConflict(
    String teacherId,
    ConflictResolution resolution, {
    Teacher? mergedTeacher,
  }) async {
    debugPrint('🔧 [TEACHER] Resolving conflict for: $teacherId with strategy: $resolution');

    try {
      final db = await database.database;
      final teacherResult = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [teacherId],
      );

      if (teacherResult.isEmpty) {
        throw Exception('Teacher not found: $teacherId');
      }

      final teacherData = teacherResult.first;
      final conflictData = teacherData['conflict_data'] as String?;

      if (conflictData == null) {
        throw Exception('No conflict data found for teacher: $teacherId');
      }

      final conflictInfo = json.decode(conflictData) as Map<String, dynamic>;
      final localData = conflictInfo['local'] as Map<String, dynamic>;
      final serverData = conflictInfo['server'] as Map<String, dynamic>;

      Map<String, dynamic> finalData;

      switch (resolution) {
        case ConflictResolution.serverWins:
          finalData = serverData;
          break;

        case ConflictResolution.clientWins:
          finalData = localData;
          break;

        case ConflictResolution.manualMerge:
          if (mergedTeacher == null) {
            throw Exception('Merged teacher data required for manual merge');
          }
          finalData = entityToMap(mergedTeacher);
          break;

        case ConflictResolution.skipSync:
          // Mark as synced without changes
          await updateSyncStatus(teacherId, SyncStatus.synced);
          return SyncResult.success();
      }

      // Apply resolution
      await _updateTeacherWithServerData(teacherId, finalData);

      // If client wins or manual merge, push to server
      if (resolution == ConflictResolution.clientWins ||
          resolution == ConflictResolution.manualMerge) {
        return await syncTeacherToServer(teacherId);
      }

      debugPrint('✅ [TEACHER] Conflict resolved: $teacherId');
      return SyncResult.success(serverData: finalData);
    } catch (e, stackTrace) {
      debugPrint('❌ [TEACHER] Conflict resolution failed: $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(teacherId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Create new teacher with sync metadata
  Future<String> createTeacherWithSync(Teacher teacher) async {
    debugPrint('➕ [TEACHER] Creating new teacher with sync: ${teacher.fullName}');

    final teacherId = generateLocalId();
    final now = DateTime.now();

    final teacherWithSync = teacher.copyWith(
      id: teacherId,
      createdAt: now,
      updatedAt: now,
    );

    // Save to database directly
    final db = await _database.database;
    await db.insert('teachers', teacherWithSync.toMap());

    // Mark as needing sync
    await markDirty(teacherId, 'New teacher created');

    // Add to sync queue
    await addToSyncQueue(teacherId, 'create', data: entityToMap(teacherWithSync));

    debugPrint('✅ [TEACHER] Created teacher with sync: $teacherId');
    return teacherId;
  }

  /// Update teacher with sync tracking
  Future<void> updateTeacherWithSync(Teacher teacher) async {
    debugPrint('✏️ [TEACHER] Updating teacher with sync: ${teacher.id}');

    final updatedTeacher = teacher.copyWith(updatedAt: DateTime.now());

    // Save to database
    // Update database directly
    final db = await _database.database;
    await db.update(
      'teachers',
      updatedTeacher.toMap(),
      where: 'id = ?',
      whereArgs: [teacher.id],
    );

    // Mark as needing sync
    await markDirty(teacher.id, 'Teacher updated');

    // Add to sync queue
    await addToSyncQueue(teacher.id, 'update', data: entityToMap(updatedTeacher));

    debugPrint('✅ [TEACHER] Updated teacher with sync: ${teacher.id}');
  }

  /// Delete teacher with sync tracking
  Future<void> deleteTeacherWithSync(String teacherId) async {
    debugPrint('🗑️ [TEACHER] Deleting teacher with sync: $teacherId');

    // Get teacher data before deletion
    final teacher = await getTeacherById(teacherId);
    if (teacher == null) {
      throw Exception('Teacher not found: $teacherId');
    }

    // Add to sync queue for deletion
    await addToSyncQueue(teacherId, 'delete', data: entityToMap(teacher));

    // Soft delete - mark as inactive instead of hard delete
    // This allows sync to complete before actual removal
    final softDeletedTeacher = teacher.copyWith(
      isActive: false,
      updatedAt: DateTime.now(),
    );

    // Perform soft delete - update database directly
    final db = await _database.database;
    await db.update(
      'teachers',
      softDeletedTeacher.toMap(),
      where: 'id = ?',
      whereArgs: [teacherId],
    );
    await markDirty(teacherId, 'Teacher deleted');

    debugPrint('✅ [TEACHER] Marked teacher for deletion: $teacherId');
  }

  /// Get teachers with sync status information
  Future<List<Map<String, dynamic>>> getTeachersWithSyncStatus({String? university}) async {
    final db = await database.database;

    String whereClause = 'is_active = 1';
    List<dynamic> whereArgs = [];

    if (university != null) {
      whereClause += ' AND university = ?';
      whereArgs.add(university);
    }

    return await db.query(
      tableName,
      where: whereClause,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'updated_at DESC',
    );
  }

  /// Force sync all teachers for a university
  Future<Map<String, SyncResult>> forceSyncUniversityTeachers(String university) async {
    debugPrint('🔄 [TEACHER] Force syncing all teachers for university: $university');

    // Mark all university teachers as dirty
    final db = await database.database;
    await db.update(
      tableName,
      {
        'is_dirty': 1,
        'sync_status': SyncStatus.pending.name,
      },
      where: 'university = ? AND is_active = 1',
      whereArgs: [university],
    );

    // Sync all pending teachers
    return await syncAllPendingTeachers();
  }

  /// Private helper methods


  /// Update local teacher with server data
  Future<void> _updateTeacherWithServerData(
    String teacherId,
    Map<String, dynamic> serverData,
  ) async {
    final db = await database.database;
    final now = DateTime.now().toIso8601String();

    // Prepare update data with sync metadata
    final updateData = Map<String, dynamic>.from(serverData);
    updateData.addAll({
      'sync_status': SyncStatus.synced.name,
      'is_dirty': 0,
      'last_synced_at': now,
      'sync_hash': generateHash(serverData),
      'conflict_data': null,
      'retry_count': 0,
      'last_error': null,
      'updated_at': now,
    });

    await db.update(
      tableName,
      updateData,
      where: 'id = ?',
      whereArgs: [teacherId],
    );
  }
}