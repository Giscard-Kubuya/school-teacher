import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/course.dart';
import '../services/database_service.dart';

/// Sync service specifically for Course entities
class CourseSyncService extends BaseSyncService<Course> {
  static final CourseSyncService _instance = CourseSyncService._internal();
  factory CourseSyncService() => _instance;
  CourseSyncService._internal();

  static CourseSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;

  @override
  String get entityType => 'course';

  /// Get course by ID directly from database
  Future<Course?> getCourseById(String courseId) async {
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [courseId],
    );
    return maps.isNotEmpty ? Course.fromMap(maps.first) : null;
  }

  @override
  String get tableName => 'courses';

  @override
  String generateLocalId() {
    return 'course_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Course course) {
    return course.toMap();
  }

  @override
  Course entityFromMap(Map<String, dynamic> map) {
    return Course.fromMap(map);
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

  /// Sync a single course to server
  Future<SyncResult> syncCourseToServer(String courseId) async {
    debugPrint('🔄 [COURSE] Starting sync to server: $courseId');

    try {
      // Update status to syncing
      await updateSyncStatus(courseId, SyncStatus.syncing);

      // Get course data
      final course = await getCourseById(courseId);
      if (course == null) {
        throw Exception('Course not found locally: $courseId');
      }

      // Generate hash for current data
      final courseMap = entityToMap(course);
      final currentHash = generateHash(courseMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [courseId],
      );

      // TODO: Replace with actual API call
      final serverResponse = await _simulateServerSync(courseMap, 'push');

      if (serverResponse.success) {
        // Sync successful
        await updateSyncStatus(
          courseId,
          SyncStatus.synced,
          serverId: serverResponse.serverData?['server_id'] as String?,
          syncVersion: serverResponse.serverData?['version'] as int? ?? 1,
        );

        debugPrint('✅ [COURSE] Successfully synced to server: $courseId');
        return SyncResult.success(serverData: serverResponse.serverData);
      } else if (serverResponse.conflictData != null) {
        // Conflict detected
        await updateSyncStatus(
          courseId,
          SyncStatus.conflict,
          conflictData: serverResponse.conflictData,
        );

        debugPrint('⚠️ [COURSE] Conflict detected: $courseId');
        return SyncResult.conflict(
          conflictData: serverResponse.conflictData!,
          suggestedResolution: serverResponse.suggestedResolution,
          serverData: serverResponse.serverData,
        );
      } else {
        // Error occurred
        await updateSyncStatus(
          courseId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        debugPrint(
            '❌ [COURSE] Sync failed: $courseId - ${serverResponse.error}');
        return SyncResult.error(serverResponse.error ?? 'Unknown error');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [COURSE] Sync exception: $courseId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(courseId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Sync course from server
  Future<SyncResult> syncCourseFromServer(String courseId,
      {String? serverId}) async {
    debugPrint('🔄 [COURSE] Starting sync from server: $courseId');

    try {
      // TODO: Replace with actual API call
      final serverResponse =
          await _simulateServerSync({'id': courseId}, 'pull');

      if (serverResponse.success && serverResponse.serverData != null) {
        final serverData = serverResponse.serverData!;
        final serverHash = generateHash(serverData);

        // Get current local data
        final db = await database.database;
        final localResult = await db.query(
          tableName,
          where: 'id = ?',
          whereArgs: [courseId],
        );

        if (localResult.isNotEmpty) {
          final localData = localResult.first;
          final localHash = generateHash(localData);

          // Check for conflicts
          if (localHash != serverHash && (localData['is_dirty'] as int) == 1) {
            // Conflict: both local and server have changes
            debugPrint('⚠️ [COURSE] Conflict detected during pull: $courseId');

            await updateSyncStatus(
              courseId,
              SyncStatus.conflict,
              conflictData: json.encode({
                'local': localData,
                'server': serverData,
                'timestamp': DateTime.now().toIso8601String(),
              }),
            );

            return SyncResult.conflict(
              conflictData:
                  json.encode({'local': localData, 'server': serverData}),
              suggestedResolution: ConflictResolution.manualMerge,
              serverData: serverData,
            );
          }
        }

        // No conflict, update with server data
        await _updateCourseWithServerData(courseId, serverData);

        debugPrint('✅ [COURSE] Successfully synced from server: $courseId');
        return SyncResult.success(serverData: serverData);
      } else {
        await updateSyncStatus(
          courseId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        return SyncResult.error(
            serverResponse.error ?? 'Failed to fetch from server');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [COURSE] Pull sync exception: $courseId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(courseId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Sync all pending courses
  Future<Map<String, SyncResult>> syncAllPendingCourses() async {
    debugPrint('🔄 [COURSE] Starting bulk sync of pending courses');

    final pendingCourses = await getEntitiesNeedingSync();
    final results = <String, SyncResult>{};

    for (final courseMap in pendingCourses) {
      final courseId = courseMap['id'] as String;
      try {
        final result = await syncCourseToServer(courseId);
        results[courseId] = result;

        // Add small delay between syncs to avoid overwhelming the server
        await Future.delayed(const Duration(milliseconds: 100));
      } catch (e) {
        results[courseId] = SyncResult.error(e.toString());
      }
    }

    debugPrint('📊 [COURSE] Bulk sync completed. Results: ${results.length}');
    return results;
  }

  /// Resolve conflict for a course
  Future<SyncResult> resolveConflict(
    String courseId,
    ConflictResolution resolution, {
    Course? mergedCourse,
  }) async {
    debugPrint(
        '🔧 [COURSE] Resolving conflict for: $courseId with strategy: $resolution');

    try {
      final db = await database.database;
      final courseResult = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [courseId],
      );

      if (courseResult.isEmpty) {
        throw Exception('Course not found: $courseId');
      }

      final courseData = courseResult.first;
      final conflictData = courseData['conflict_data'] as String?;

      if (conflictData == null) {
        throw Exception('No conflict data found for course: $courseId');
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
          if (mergedCourse == null) {
            throw Exception('Merged course data required for manual merge');
          }
          finalData = entityToMap(mergedCourse);
          break;

        case ConflictResolution.skipSync:
          // Mark as synced without changes
          await updateSyncStatus(courseId, SyncStatus.synced);
          return SyncResult.success();
      }

      // Apply resolution
      await _updateCourseWithServerData(courseId, finalData);

      // If client wins or manual merge, push to server
      if (resolution == ConflictResolution.clientWins ||
          resolution == ConflictResolution.manualMerge) {
        return await syncCourseToServer(courseId);
      }

      debugPrint('✅ [COURSE] Conflict resolved: $courseId');
      return SyncResult.success(serverData: finalData);
    } catch (e, stackTrace) {
      debugPrint('❌ [COURSE] Conflict resolution failed: $courseId - $e');
      debugPrint('Stack trace: $stackTrace');

      await updateSyncStatus(courseId, SyncStatus.error, error: e.toString());
      return SyncResult.error(e.toString());
    }
  }

  /// Create new course with sync metadata
  Future<String> createCourseWithSync(Course course) async {
    debugPrint(
        '➕ [COURSE] Creating new course with sync: ${course.courseName}');

    final courseId = generateLocalId();
    final now = DateTime.now();

    final courseWithSync = course.copyWith(
      id: courseId,
      createdAt: now,
      updatedAt: now,
    );

    // Save to database directly
    final db = await _database.database;
    await db.insert('courses', courseWithSync.toMap());

    // Mark as needing sync
    await markDirty(courseId, 'New course created');

    // Add to sync queue
    await addToSyncQueue(courseId, 'create', data: entityToMap(courseWithSync));

    debugPrint('✅ [COURSE] Created course with sync: $courseId');
    return courseId;
  }

  /// Update course with sync tracking
  Future<void> updateCourseWithSync(Course course) async {
    debugPrint('✏️ [COURSE] Updating course with sync: ${course.id}');

    final updatedCourse = course.copyWith(updatedAt: DateTime.now());

    // Save to database
    // Update database directly
    final db = await _database.database;
    await db.update(
      'courses',
      updatedCourse.toMap(),
      where: 'id = ?',
      whereArgs: [course.id],
    );

    // Mark as needing sync
    await markDirty(course.id, 'Course updated');

    // Add to sync queue
    await addToSyncQueue(course.id, 'update', data: entityToMap(updatedCourse));

    debugPrint('✅ [COURSE] Updated course with sync: ${course.id}');
  }

  /// Delete course with sync tracking
  Future<void> deleteCourseWithSync(String courseId) async {
    debugPrint('🗑️ [COURSE] Deleting course with sync: $courseId');

    // Get course data before deletion
    final course = await getCourseById(courseId);
    if (course == null) {
      throw Exception('Course not found: $courseId');
    }

    // Add to sync queue for deletion
    await addToSyncQueue(courseId, 'delete', data: entityToMap(course));

    // Soft delete - mark as inactive instead of hard delete
    // This allows sync to complete before actual removal
    final softDeletedCourse = course.copyWith(
      isActive: false,
      updatedAt: DateTime.now(),
    );

    // Perform soft delete - update database directly
    final db = await _database.database;
    await db.update(
      'courses',
      softDeletedCourse.toMap(),
      where: 'id = ?',
      whereArgs: [courseId],
    );
    await markDirty(courseId, 'Course deleted');

    debugPrint('✅ [COURSE] Marked course for deletion: $courseId');
  }

  /// Get courses with sync status information
  Future<List<Map<String, dynamic>>> getCoursesWithSyncStatus(
      String teacherId) async {
    final db = await database.database;
    return await db.query(
      tableName,
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
      orderBy: 'updated_at DESC',
    );
  }

  /// Force sync all courses for a teacher
  Future<Map<String, SyncResult>> forceSyncTeacherCourses(
      String teacherId) async {
    debugPrint('🔄 [COURSE] Force syncing all courses for teacher: $teacherId');

    // Mark all teacher courses as dirty
    final db = await database.database;
    await db.update(
      tableName,
      {
        'is_dirty': 1,
        'sync_status': SyncStatus.pending.name,
      },
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
    );

    // Sync all pending courses
    return await syncAllPendingCourses();
  }

  /// Private helper methods

  /// Simulate server sync for testing (replace with actual API calls)
  Future<SyncResult> _simulateServerSync(
    Map<String, dynamic> data,
    String operation,
  ) async {
    debugPrint('🔧 [COURSE] Simulating server sync: $operation');

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500, microseconds: 1000));

    // Simulate different scenarios based on course data
    final courseId = data['id'] as String;

    // Simulate success for most cases
    if (courseId.contains('error')) {
      return SyncResult.error('Simulated server error');
    }

    if (courseId.contains('conflict')) {
      return SyncResult.conflict(
        conflictData: json.encode({
          'local': data,
          'server': {
            ...data,
            'course_name': '${data['course_name']} (Server Version)'
          },
          'timestamp': DateTime.now().toIso8601String(),
        }),
        suggestedResolution: ConflictResolution.manualMerge,
      );
    }

    // Simulate successful sync
    return SyncResult.success(
      serverData: {
        ...data,
        'server_id': 'srv_$courseId',
        'version': 1,
        'last_synced_at': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Update local course with server data
  Future<void> _updateCourseWithServerData(
    String courseId,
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
      whereArgs: [courseId],
    );
  }
}
