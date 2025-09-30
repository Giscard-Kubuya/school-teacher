import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/course.dart';
import '../models/teacher.dart';
import '../models/document.dart';
import '../models/schedule.dart';
import '../models/assignment.dart';
import '../models/finance.dart';
import '../api/course_api_service.dart' as api;
import '../api/teacher_api_service.dart';
import '../api/document_api_service.dart';
import '../api/schedule_api_service.dart';
import '../api/assignment_api_service.dart';
import '../api/transaction_api_service.dart';
import '../api/api_service.dart';
import '../services/database_service.dart';
import 'sync_models.dart';
import 'teacher_sync_service.dart';
import 'schedule_sync_service.dart';
import 'assignment_sync_service.dart';
import 'transaction_sync_service.dart';

/// Comprehensive sync manager for bidirectional synchronization
/// This handles the complex logic of syncing between local SQLite and remote API
///
/// Key Features:
/// - Automatic background sync every 30 seconds when connected
/// - Conflict detection and resolution
/// - Hash-based change detection
/// - Teacher-scoped operations
/// - Network-aware operation
class SyncManager {
  static final SyncManager _instance = SyncManager._internal();
  factory SyncManager() => _instance;
  SyncManager._internal();

  static SyncManager get instance => _instance;

  final api.CourseApiService _courseApiService = api.CourseApiService.instance;
  final TeacherApiService _teacherApiService = TeacherApiService.instance;
  final DocumentApiService _documentApiService = DocumentApiService.instance;
  final ScheduleApiService _scheduleApiService = ScheduleApiService.instance;
  final AssignmentApiService _assignmentApiService = AssignmentApiService.instance;
  final TransactionApiService _transactionApiService = TransactionApiService.instance;
  final TeacherSyncService _teacherSyncService = TeacherSyncService.instance;
  final ScheduleSyncService _scheduleSyncService = ScheduleSyncService.instance;
  final AssignmentSyncService _assignmentSyncService = AssignmentSyncService.instance;
  final TransactionSyncService _transactionSyncService = TransactionSyncService.instance;
  final DatabaseService _database = DatabaseService.instance;

  Timer? _syncTimer;
  bool _isSyncing = false;
  StreamController<SyncEvent>? _syncEventController;

  /// Stream of sync events for UI to listen to
  Stream<SyncEvent> get syncEvents {
    _syncEventController ??= StreamController<SyncEvent>.broadcast();
    return _syncEventController!.stream;
  }

  // =============================================================================
  // SYNC LIFECYCLE MANAGEMENT
  // =============================================================================

  /// Initialize sync manager and start background sync
  Future<void> initialize() async {
    debugPrint('🚀 SyncManager: Initializing...');

    // Check initial connectivity and perform initial sync
    await performInitialSync();

    // Start periodic sync timer (every 30 seconds)
    startPeriodicSync();

    debugPrint('✅ SyncManager: Initialized successfully');
  }

  /// Start periodic background sync
  void startPeriodicSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (!_isSyncing) {
        _performBackgroundSync();
      }
    });
    debugPrint('⏰ SyncManager: Periodic sync started (30s interval)');
  }

  /// Stop periodic sync
  void stopPeriodicSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
    debugPrint('⏸️ SyncManager: Periodic sync stopped');
  }

  /// Dispose sync manager
  void dispose() {
    stopPeriodicSync();
    _syncEventController?.close();
    _syncEventController = null;
    debugPrint('🗑️ SyncManager: Disposed');
  }

  // =============================================================================
  // BIDIRECTIONAL SYNC OPERATIONS
  // =============================================================================

  /// Perform initial sync when app starts
  Future<void> performInitialSync() async {
    debugPrint('🎯 SyncManager: Performing initial sync...');

    _emitSyncEvent(SyncEvent(
      type: SyncEventType.started,
      message: 'Performing initial sync...',
    ));

    try {
      // Step 1: Sync teachers first (required for foreign key constraints)
      debugPrint(
          '🔄 [SYNC ORDER] Step 1: Syncing teachers (main entity, no dependencies)');
      await performTeacherSync();

      final activeTeachers = await _getActiveTeachers();

      // Step 2: Sync transactions (depends ONLY on teachers)
      if (activeTeachers.isNotEmpty) {
        debugPrint(
            '🔄 [SYNC ORDER] Step 2: Syncing transactions (depends on teachers only)');
        for (final teacher in activeTeachers) {
          debugPrint('💰 Syncing transactions for teacher: ${teacher.fullName}');
          await syncTransactionsForTeacher(teacher.id);
        }
      }

      // Step 3: Sync courses for all active teachers (depends on teachers)
      if (activeTeachers.isNotEmpty) {
        debugPrint(
            '🔄 [SYNC ORDER] Step 3: Syncing courses for ${activeTeachers.length} teachers');
        for (final teacher in activeTeachers) {
          debugPrint(
              '🔄 SyncManager: Starting bidirectional sync for teacher: ${teacher.id}');
          await performBidirectionalSyncForTeacher(teacher.id);
        }

        // Step 3.1: Retry any courses that failed due to dependency errors
        debugPrint(
            '🔄 [SYNC ORDER] Step 3.1: Retrying dependency-failed courses');
        for (final teacher in activeTeachers) {
          await retryCoursesWithDependencyErrors(teacher.id);
        }
      } else {
        debugPrint('⚠️ No active teachers found, skipping course sync');
      }

      // Step 4: Sync entities that depend on both Teachers AND Courses
      // TODO: Add Grade sync (depends on Teachers + Courses + Students)

      // Assignment sync (depends on Teachers + Courses)
      if (activeTeachers.isNotEmpty) {
        debugPrint(
            '🔄 [SYNC ORDER] Step 4: Syncing entities that depend on Teachers + Courses');
        for (final teacher in activeTeachers) {
          debugPrint('📋 Syncing assignments for teacher: ${teacher.fullName}');
          await syncAssignmentsForTeacher(teacher.id);
        }
      }

      // Document sync (depends on Teachers + Courses)
      if (activeTeachers.isNotEmpty) {
        for (final teacher in activeTeachers) {
          debugPrint('📄 Syncing documents for teacher: ${teacher.fullName}');
          await syncDocumentsForTeacher(teacher.id);
        }

        // Schedule sync (depends on Teachers + Courses)
        for (final teacher in activeTeachers) {
          debugPrint('📅 Syncing schedules for teacher: ${teacher.fullName}');
          await syncSchedulesForTeacher(teacher.id);
        }
      } else {
        debugPrint(
            '⚠️ No active teachers found, skipping dependent entity sync');
      }

      _emitSyncEvent(SyncEvent(
        type: SyncEventType.completed,
        message: 'Initial sync completed successfully',
      ));
    } catch (e) {
      debugPrint('❌ SyncManager: Initial sync failed: $e');
      _emitSyncEvent(SyncEvent(
        type: SyncEventType.error,
        message: 'Initial sync failed: $e',
      ));
    }
  }

  /// Perform background sync (silent)
  Future<void> _performBackgroundSync() async {
    if (_isSyncing) return;

    try {
      _isSyncing = true;

      // Check connectivity first
      final isConnected = await ApiService.instance.checkConnectivity();
      if (!isConnected) {
        debugPrint('📡 SyncManager: No connectivity, skipping background sync');
        return;
      }

      debugPrint('🔄 SyncManager: Background sync started');

      // Step 1: Sync teachers first
      await performTeacherSync();

      final activeTeachers = await _getActiveTeachers();

      // Step 2: Sync transactions (depends ONLY on teachers)
      if (activeTeachers.isNotEmpty) {
        for (final teacher in activeTeachers) {
          debugPrint('💰 Syncing transactions for teacher: ${teacher.fullName}');
          await syncTransactionsForTeacher(teacher.id);
        }
      }

      // Step 3: Sync courses for all active teachers (depends on teachers)
      if (activeTeachers.isNotEmpty) {
        for (final teacher in activeTeachers) {
          await performBidirectionalSyncForTeacher(teacher.id);
        }
      } else {
        debugPrint('⚠️ No active teachers found, skipping course sync');
      }

      // Step 4: Sync entities that depend on both Teachers AND Courses

      // Assignment sync (depends on Teachers + Courses)
      if (activeTeachers.isNotEmpty) {
        for (final teacher in activeTeachers) {
          debugPrint('📋 Syncing assignments for teacher: ${teacher.fullName}');
          await syncAssignmentsForTeacher(teacher.id);
        }
      }

      // Document sync (depends on Teachers + Courses)
      if (activeTeachers.isNotEmpty) {
        for (final teacher in activeTeachers) {
          debugPrint('📄 Syncing documents for teacher: ${teacher.fullName}');
          await syncDocumentsForTeacher(teacher.id);
        }

        // Schedule sync (depends on Teachers + Courses)
        for (final teacher in activeTeachers) {
          debugPrint('📅 Syncing schedules for teacher: ${teacher.fullName}');
          await syncSchedulesForTeacher(teacher.id);
        }
      } else {
        debugPrint(
            '⚠️ No active teachers found, skipping dependent entity sync');
      }

      debugPrint('✅ SyncManager: Background sync completed');
    } catch (e) {
      debugPrint('❌ SyncManager: Background sync failed: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Perform manual sync (with UI feedback)
  Future<api.SyncResult> performManualSync(String teacherId) async {
    debugPrint('👆 SyncManager: Manual sync requested for teacher: $teacherId');

    _emitSyncEvent(SyncEvent(
      type: SyncEventType.started,
      message: 'Syncing courses...',
    ));

    try {
      final result = await performBidirectionalSyncForTeacher(teacherId);

      _emitSyncEvent(SyncEvent(
        type: SyncEventType.completed,
        message: 'Sync completed: ${result.syncedCount} courses synced',
      ));

      return result;
    } catch (e) {
      debugPrint('❌ SyncManager: Manual sync failed: $e');

      _emitSyncEvent(SyncEvent(
        type: SyncEventType.error,
        message: 'Sync failed: $e',
      ));

      return api.SyncResult(
        serverCourses: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Core bidirectional sync logic for a specific teacher
  Future<api.SyncResult> performBidirectionalSyncForTeacher(
      String teacherId) async {
    debugPrint(
        '🔄 SyncManager: Starting bidirectional sync for teacher: $teacherId');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local changes to server
      final pushResult = await _pushLocalChangesToServer(teacherId);
      syncedCount += pushResult.syncedCount.toInt();
      conflictsCount += pushResult.conflictsCount.toInt();
      errorsCount += pushResult.errorsCount.toInt();

      // Step 2: Pull server changes to local
      final pullResult = await _pullServerChangesToLocal(teacherId);
      syncedCount += pullResult.syncedCount.toInt();
      conflictsCount += pullResult.conflictsCount.toInt();
      errorsCount += pullResult.errorsCount.toInt();

      // Step 3: Return empty server courses (optimization - avoiding unnecessary API call)
      // The calling code doesn't need the complete server state, just sync counts
      final serverCourses = <Course>[];

      final finalResult = api.SyncResult(
        serverCourses: serverCourses,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );

      debugPrint(
          '✅ SyncManager: Bidirectional sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return finalResult;
    } catch (e) {
      debugPrint('❌ SyncManager: Bidirectional sync failed: $e');
      rethrow;
    }
  }

  // =============================================================================
  // PUSH OPERATIONS (Local → Server)
  // =============================================================================

  /// Push local changes to server
  Future<api.SyncResult> _pushLocalChangesToServer(String teacherId) async {
    debugPrint('📤 SyncManager: Pushing local changes to server...');

    try {
      final db = await _database.database;

      // Get all dirty courses for this teacher
      final dirtyCourses = await db.query(
        'courses',
        where: 'teacher_id = ? AND is_dirty = 1 AND is_active = 1',
        whereArgs: [teacherId],
      );

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      for (final courseMap in dirtyCourses) {
        try {
          final course = Course.fromMap(courseMap);

          // Skip if already synced and not dirty
          if ((courseMap['is_dirty'] as int) == 0) {
            debugPrint(
                '⏭️ Skipping already synced course: ${course.courseName}');
            continue;
          }

          debugPrint(
              '📤 Pushing course: ${course.courseName} with ID: ${course.id}');

          // Even with unified IDs, we still need to ensure teacher exists on server for foreign key constraints
          final serverTeacherId =
              await _ensureTeacherExistsOnServer(course.teacherId);
          if (serverTeacherId == null) {
            errorsCount++;
            debugPrint(
                '❌ Cannot sync course ${course.courseName}: Teacher ${course.teacherId} not found on server');

            // Mark course with dependency error for later retry
            await _markCourseWithDependencyError(
                course.id, 'Missing teacher dependency: ${course.teacherId}');
            continue;
          }

          // Create a course copy with the correct server teacher ID for API submission
          final courseForServer = course.copyWith(teacherId: serverTeacherId);
          debugPrint(
              '📤 Sending course with teacher_id: $serverTeacherId (was: ${course.teacherId})');

          ApiResponse<Course> response;

          // Check if course exists on server by trying to update first
          response = await _courseApiService.updateCourse(courseForServer);

          if (!response.success &&
              response.error?.contains('not found') == true) {
            // Course doesn't exist on server - create it
            response = await _courseApiService.createCourse(courseForServer);
          }

          if (response.success) {
            final serverCourse = response.data!;

            // Update local course with server data and mark as synced
            await _updateLocalCourseAfterSync(course.id, serverCourse);
            syncedCount++;

            debugPrint('✅ Successfully pushed course: ${course.courseName}');
          } else {
            errorsCount++;
            debugPrint(
                '❌ Failed to push course: ${course.courseName} - ${response.error}');
          }
        } catch (e) {
          errorsCount++;
          debugPrint('❌ Error pushing course: $e');
        }
      }

      debugPrint(
          '📤 Push completed - Synced: $syncedCount, Errors: $errorsCount');
      return api.SyncResult(
        serverCourses: [],
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Push operation failed: $e');
      rethrow;
    }
  }

  // =============================================================================
  // PULL OPERATIONS (Server → Local)
  // =============================================================================

  /// Pull server changes to local
  Future<api.SyncResult> _pullServerChangesToLocal(String teacherId) async {
    debugPrint('📥 SyncManager: Pulling server changes to local...');

    try {
      // Optimize: Only fetch courses that need syncing (pending status)
      final serverResponse = await _courseApiService.getCoursesByTeacher(
        teacherId,
        onlyPendingSync: true, // Only pull data that needs syncing
      );

      if (!serverResponse.success) {
        throw Exception(
            'Failed to fetch server courses: ${serverResponse.error}');
      }

      final serverCourses = serverResponse.data!;
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Get all local courses for comparison
      final db = await _database.database;
      final localCourses = await db.query(
        'courses',
        where: 'teacher_id = ? AND is_active = 1',
        whereArgs: [teacherId],
      );

      // Map by ID for proper matching (unified ID system)
      final localCourseById = <String, Map<String, dynamic>>{};

      // Also track courses by content fingerprint to detect duplicates
      final localCoursesByFingerprint = <String, Map<String, dynamic>>{};

      for (final course in localCourses) {
        final courseId = course['id'] as String;

        // Create content fingerprint (course_code + teacher_id + semester + academic_year)
        final fingerprint =
            '${course['course_code']}_${course['teacher_id']}_${course['semester']}_${course['academic_year']}';

        localCourseById[courseId] = course;
        localCoursesByFingerprint[fingerprint] = course;
      }

      // Process each server course
      for (final serverCourse in serverCourses) {
        try {
          final localCourse = localCourseById[serverCourse.id];

          if (localCourse == null) {
            // Check if this might be a duplicate by content fingerprint
            final serverFingerprint =
                '${serverCourse.courseCode}_${serverCourse.teacherId}_${serverCourse.semester}_${serverCourse.academicYear}';
            final duplicateLocalCourse =
                localCoursesByFingerprint[serverFingerprint];

            if (duplicateLocalCourse != null) {
              // This is likely the same course with a different ID - skip to avoid duplicates
              debugPrint(
                  '🔗 Found matching local course by fingerprint, but different ID: ${serverCourse.courseName}');
              debugPrint(
                  '   Local ID: ${duplicateLocalCourse['id']}, Server ID: ${serverCourse.id}');
              // In unified ID system, this shouldn't happen, but we'll skip to avoid duplicates
              continue;
            } else {
              // Truly new course from server - insert locally
              await _insertCourseFromServer(serverCourse);
              syncedCount++;
              debugPrint(
                  '📥 Inserted new course from server: ${serverCourse.courseName}');
            }
          } else {
            // Existing course - check for conflicts and update
            final hasConflict =
                await _checkForConflict(serverCourse, localCourse);

            if (hasConflict) {
              conflictsCount++;
              debugPrint(
                  '⚠️ Conflict detected for course: ${serverCourse.courseName}');
              await _handleConflict(serverCourse, localCourse);
            } else {
              // No conflict - check if update is needed
              final needsUpdate =
                  await _courseNeedsUpdate(serverCourse, localCourse);

              if (needsUpdate) {
                await _updateLocalCourseFromServer(serverCourse);
                // After updating local, also mark server as synced
                await _markServerCourseAsSynced(serverCourse.id);
                syncedCount++;
                debugPrint(
                    '📥 Updated course from server: ${serverCourse.courseName}');
              } else {
                // Check if server has pending status and needs sync completion
                if (await _hasServerPendingStatus(serverCourse.id)) {
                  await _markServerCourseAsSynced(serverCourse.id);
                  debugPrint(
                      '🔄 Marked server course as synced: ${serverCourse.courseName}');
                } else {
                  debugPrint(
                      '⏭️ Course already up to date: ${serverCourse.courseName}');
                }
              }
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint(
              '❌ Error processing server course ${serverCourse.courseName}: $e');
        }
      }

      debugPrint(
          '📥 Pull completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return api.SyncResult(
        serverCourses: serverCourses,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Pull operation failed: $e');
      rethrow;
    }
  }

  // =============================================================================
  // CONFLICT DETECTION AND RESOLUTION
  // =============================================================================

  /// Check if there's a conflict between server and local course
  Future<bool> _checkForConflict(
      Course serverCourse, Map<String, dynamic> localCourse) async {
    // If local course is dirty and server course has been updated, it's a conflict
    final isDirty = (localCourse['is_dirty'] as int) == 1;
    final localUpdated = DateTime.parse(localCourse['updated_at'] as String);
    final serverUpdated = serverCourse.updatedAt;

    // Simple conflict detection: both have been modified
    return isDirty && serverUpdated.isAfter(localUpdated);
  }

  /// Check if local course needs to be updated with server data
  Future<bool> _courseNeedsUpdate(
      Course serverCourse, Map<String, dynamic> localCourse) async {
    // Don't update if local course is dirty (has unsaved changes)
    final isDirty = (localCourse['is_dirty'] as int) == 1;
    if (isDirty) {
      return false;
    }

    // First check if there are data differences
    final hasDataDifferences =
        await _hasRealDataDifferences(serverCourse, localCourse);

    if (hasDataDifferences) {
      debugPrint(
          '🔍 Data differences found, update needed for: ${serverCourse.courseName}');
      return true;
    }

    // If no data differences, check timestamps to be sure
    final localUpdated = DateTime.parse(localCourse['updated_at'] as String);
    final serverUpdated = serverCourse.updatedAt;

    if (serverUpdated.isAfter(localUpdated)) {
      debugPrint(
          '⏰ Server timestamp newer, update needed for: ${serverCourse.courseName}');
      return true;
    }

    return false;
  }

  /// Handle conflict between server and local course with timestamp-based resolution
  Future<void> _handleConflict(
      Course serverCourse, Map<String, dynamic> localCourse) async {
    debugPrint('⚠️ Handling conflict for course: ${serverCourse.courseName}');

    try {
      final db = await _database.database;

      // Parse timestamps for comparison
      final localUpdated = DateTime.parse(localCourse['updated_at'] as String);
      final serverUpdated = serverCourse.updatedAt;

      debugPrint('🕐 Conflict timestamps:');
      debugPrint('   Local:  $localUpdated');
      debugPrint('   Server: $serverUpdated');

      // Compare actual course data to see if there are real differences
      final hasRealDifferences =
          await _hasRealDataDifferences(serverCourse, localCourse);

      if (!hasRealDifferences) {
        // No real differences - just sync metadata mismatch, update to synced
        debugPrint(
            '✅ No real data differences found, updating to synced status');
        await _markCourseAsSynced(serverCourse.id, serverCourse);
        return;
      }

      // Real differences exist - apply timestamp-based resolution
      if (serverUpdated.isAfter(localUpdated)) {
        // Server version is newer - server wins
        debugPrint('🔥 Server version is newer - applying server changes');
        await _applyServerVersion(serverCourse, localCourse);

        // Update local database with server data
        await _updateLocalCourseFromServer(serverCourse);
        await _markCourseAsSynced(serverCourse.id, serverCourse);

        debugPrint('✅ Conflict resolved: Server version applied (newer)');
      } else if (localUpdated.isAfter(serverUpdated)) {
        // Local version is newer - local wins, push to server
        debugPrint(
            '🔥 Local version is newer - pushing local changes to server');
        await _pushLocalVersionToServer(serverCourse.id, localCourse);

        debugPrint(
            '✅ Conflict resolved: Local version pushed to server (newer)');
      } else {
        // Same timestamp - unlikely but possible, default to server
        debugPrint('⚠️ Same timestamps - defaulting to server version');
        await _updateLocalCourseFromServer(serverCourse);
        await _markCourseAsSynced(serverCourse.id, serverCourse);

        debugPrint(
            '✅ Conflict resolved: Server version applied (same timestamp)');
      }
    } catch (e) {
      debugPrint('❌ Failed to handle conflict: $e');

      // Fallback: Mark as conflict for manual resolution
      await _markCourseAsConflicted(
          serverCourse, localCourse, 'Automatic resolution failed: $e');
      rethrow;
    }
  }

  // =============================================================================
  // CONFLICT RESOLUTION HELPERS
  // =============================================================================

  /// Check if there are real data differences between server and local course
  Future<bool> _hasRealDataDifferences(
      Course serverCourse, Map<String, dynamic> localCourse) async {
    // Compare key fields that matter for conflict detection
    final localCourseName = localCourse['course_name'] as String?;
    final localDescription = localCourse['description'] as String?;
    final localCredits = localCourse['credits'] as int?;
    final localMaxStudents = localCourse['max_students'] as int?;
    final localStatus = localCourse['status'] as String?;
    final localCategory = localCourse['category'] as String?;
    final localLevel = localCourse['level'] as String?;

    // Compare meaningful data fields (ignoring sync metadata)
    final hasDifferences = serverCourse.courseName != localCourseName ||
        serverCourse.description != localDescription ||
        serverCourse.credits != localCredits ||
        serverCourse.maxStudents != localMaxStudents ||
        serverCourse.status.name != localStatus ||
        serverCourse.category.name != localCategory ||
        serverCourse.level.name != localLevel;

    if (hasDifferences) {
      debugPrint('📊 Data differences detected:');
      debugPrint('   Name: "${serverCourse.courseName}" vs "$localCourseName"');
      debugPrint(
          '   Desc: "${serverCourse.description}" vs "$localDescription"');
      debugPrint('   Credits: ${serverCourse.credits} vs $localCredits');
      debugPrint('   Status: ${serverCourse.status} vs $localStatus');
    }

    return hasDifferences;
  }

  /// Mark course as synced with proper metadata
  Future<void> _markCourseAsSynced(String courseId, Course serverCourse) async {
    final db = await _database.database;

    await db.update(
      'courses',
      {
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1, // Reset to 1 after successful sync
        'conflict_data': null, // Clear any previous conflict data
      },
      where: 'id = ?',
      whereArgs: [courseId],
    );

    debugPrint('✅ Course marked as synced: $courseId');
  }

  /// Apply server version changes (log what's being changed)
  Future<void> _applyServerVersion(
      Course serverCourse, Map<String, dynamic> localCourse) async {
    debugPrint('📥 Applying server version changes:');
    debugPrint('   Overriding local data with server data');
    debugPrint('   Local updated_at: ${localCourse['updated_at']}');
    debugPrint('   Server updated_at: ${serverCourse.updatedAt}');

    // The actual data update happens in _updateLocalCourseFromServer
    // This method is for logging and potential future server-side notifications
  }

  /// Push local version to server (newer local data wins)
  Future<void> _pushLocalVersionToServer(
      String courseId, Map<String, dynamic> localCourse) async {
    try {
      // Convert local course map to Course object
      final localCourseObj = Course.fromMap(localCourse);

      debugPrint(
          '📤 Pushing newer local version to server: ${localCourseObj.courseName}');

      // Push to server using the existing push logic
      final response = await _courseApiService.updateCourse(localCourseObj);

      if (response.success) {
        // Update local sync metadata to mark as synced
        final db = await _database.database;
        await db.update(
          'courses',
          {
            'is_dirty': 0,
            'sync_status': SyncStatus.synced.name,
            'last_synced_at': DateTime.now().toIso8601String(),
            'conflict_data': null,
          },
          where: 'id = ?',
          whereArgs: [courseId],
        );

        debugPrint('✅ Local version successfully pushed and synced: $courseId');
      } else {
        throw Exception('Failed to push local version: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Failed to push local version to server: $e');
      rethrow;
    }
  }

  /// Mark course as conflicted (fallback for failed automatic resolution)
  Future<void> _markCourseAsConflicted(Course serverCourse,
      Map<String, dynamic> localCourse, String reason) async {
    final db = await _database.database;

    final conflictData = {
      'local': localCourse,
      'server': serverCourse.toMap(),
      'timestamp': DateTime.now().toIso8601String(),
      'reason': reason,
    };

    await db.update(
      'courses',
      {
        'sync_status': SyncStatus.conflict.name,
        'conflict_data': jsonEncode(conflictData),
        'last_synced_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [serverCourse.id],
    );

    debugPrint(
        '⚠️ Course marked as conflicted: ${serverCourse.courseName} - $reason');
  }

  /// Check if server course has pending sync status
  /// Since we fetch only pending courses (onlyPendingSync: true),
  /// any course that reaches this point has pending status on the server
  Future<bool> _hasServerPendingStatus(String courseId) async {
    // Since we only pull courses with pending sync status,
    // any course that reaches this point has pending status
    debugPrint('🔍 Course $courseId was fetched with pending status');
    return true;
  }

  /// Mark server course as synced (update server sync status)
  Future<void> _markServerCourseAsSynced(String courseId) async {
    try {
      debugPrint(
          '📡 Updating server sync status to synced for course: $courseId');

      // Use the bulk sync API to mark this course as synced on the server
      final response = await _courseApiService.bulkSyncCourses(
        courseIds: [courseId],
        operation: 'mark_synced',
      );

      if (response.success) {
        debugPrint('✅ Server course marked as synced: $courseId');
      } else {
        debugPrint(
            '❌ Failed to mark server course as synced: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Error updating server sync status: $e');
      // Don't rethrow - local update succeeded, server sync status is less critical
    }
  }

  // =============================================================================
  // DATABASE OPERATIONS
  // =============================================================================

  /// Insert new course from server into local database
  Future<void> _insertCourseFromServer(Course serverCourse) async {
    try {
      final db = await _database.database;

      final courseData = serverCourse.toMap();
      courseData.addAll({
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_hash': _generateHash(courseData),
        'sync_version': 1,
      });

      await db.insert('courses', courseData);
      debugPrint('📥 Inserted course from server: ${serverCourse.courseName}');
    } catch (e) {
      debugPrint('❌ Failed to insert course from server: $e');
      rethrow;
    }
  }

  /// Update local course after successful sync to server
  Future<void> _updateLocalCourseAfterSync(
      String localCourseId, Course serverCourse) async {
    try {
      final db = await _database.database;

      // In unified ID system, server and local use same ID
      // Update local course with sync metadata only
      final updateData = {
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRows = await db.update(
        'courses',
        updateData,
        where: 'id = ?',
        whereArgs: [localCourseId],
      );

      if (updatedRows > 0) {
        debugPrint(
            '✅ Marked local course as synced: ${serverCourse.courseName} (ID: ${serverCourse.id})');
      } else {
        debugPrint('⚠️ No local course found to update: $localCourseId');
      }
    } catch (e) {
      debugPrint('❌ Failed to update local course after sync: $e');
      rethrow;
    }
  }

  /// Update local course with server data
  Future<void> _updateLocalCourseFromServer(Course serverCourse) async {
    try {
      final db = await _database.database;

      // In unified ID system, local and server use same ID
      final localCourseId = serverCourse.id;

      // Update only necessary fields, preserving local ID
      final updateData = {
        'course_code': serverCourse.courseCode,
        'course_name': serverCourse.courseName,
        'department': serverCourse.department,
        'semester': serverCourse.semester,
        'academic_year': serverCourse.academicYear,
        'credits': serverCourse.credits,
        'description': serverCourse.description,
        'max_students': serverCourse.maxStudents,
        'enrolled_students': serverCourse.enrolledStudents,
        'status': serverCourse.status.name,
        'category': serverCourse.category.name,
        'level': serverCourse.level.name,
        'is_active': serverCourse.isActive ? 1 : 0,
        'updated_at': serverCourse.updatedAt.toIso8601String(),
        // Sync metadata
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1,
      };

      final updatedRows = await db.update(
        'courses',
        updateData,
        where: 'id = ?',
        whereArgs: [localCourseId],
      );

      if (updatedRows > 0) {
        debugPrint('📥 Updated local course: ${serverCourse.courseName}');
      } else {
        debugPrint('⚠️ Failed to update local course: $localCourseId');
      }
    } catch (e) {
      debugPrint('❌ Failed to update local course: $e');
      rethrow;
    }
  }

  // =============================================================================
  // TEACHER SYNC OPERATIONS
  // =============================================================================

  /// Perform teacher sync operations
  Future<TeacherSyncResult> performTeacherSync({String? university}) async {
    debugPrint('🔄 SyncManager: Starting teacher sync...');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local teacher changes to server
      final pushResult = await _pushTeacherChangesToServer(university);
      syncedCount += pushResult.syncedCount;
      conflictsCount += pushResult.conflictsCount;
      errorsCount += pushResult.errorsCount;

      // Step 2: Pull server teacher changes to local
      final pullResult = await _pullTeacherChangesToLocal(university);
      syncedCount += pullResult.syncedCount;
      conflictsCount += pullResult.conflictsCount;
      errorsCount += pullResult.errorsCount;

      // Step 3: Get final server state
      final serverResponse =
          await _teacherApiService.getTeachers(university: university);
      final serverTeachers =
          serverResponse.success ? serverResponse.data! : <Teacher>[];

      final finalResult = TeacherSyncResult(
        serverTeachers: serverTeachers,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );

      debugPrint(
          '✅ SyncManager: Teacher sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return finalResult;
    } catch (e) {
      debugPrint('❌ SyncManager: Teacher sync failed: $e');
      return const TeacherSyncResult(
        serverTeachers: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Push local teacher changes to server
  Future<TeacherSyncResult> _pushTeacherChangesToServer(
      String? university) async {
    debugPrint('📤 SyncManager: Pushing teacher changes to server...');

    try {
      final db = await _database.database;

      // Get all dirty teachers
      String whereClause = 'is_dirty = 1 AND is_active = 1';
      List<dynamic> whereArgs = [];

      if (university != null) {
        whereClause += ' AND university = ?';
        whereArgs.add(university);
      }

      final dirtyTeachers = await db.query(
        'teachers',
        where: whereClause,
        whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      );

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      for (final teacherMap in dirtyTeachers) {
        try {
          final teacher = Teacher.fromMap(teacherMap);

          // Skip if already synced and not dirty
          if ((teacherMap['is_dirty'] as int) == 0) {
            debugPrint(
                '⏭️ Skipping already synced teacher: ${teacher.fullName}');
            continue;
          }

          debugPrint(
              '📤 Pushing teacher: ${teacher.fullName} with ID: ${teacher.id}');

          // Push to server using unified ID
          final response =
              await _teacherApiService.pushTeacherToServer(teacher);

          if (response.success) {
            final serverTeacher = response.data!;

            // Update local teacher with server data and mark as synced
            await _updateLocalTeacherAfterSync(teacher.id, serverTeacher);
            syncedCount++;

            debugPrint('✅ Successfully pushed teacher: ${teacher.fullName}');
          } else {
            errorsCount++;
            debugPrint(
                '❌ Failed to push teacher: ${teacher.fullName} - ${response.error}');
          }
        } catch (e) {
          errorsCount++;
          debugPrint('❌ Error pushing teacher: $e');
        }
      }

      debugPrint(
          '📤 Teacher push completed - Synced: $syncedCount, Errors: $errorsCount');
      return TeacherSyncResult(
        serverTeachers: [],
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Teacher push operation failed: $e');
      rethrow;
    }
  }

  /// Pull server teacher changes to local
  Future<TeacherSyncResult> _pullTeacherChangesToLocal(
      String? university) async {
    debugPrint('📥 SyncManager: Pulling teacher changes to local...');

    try {
      // Get all teachers from server
      final serverResponse =
          await _teacherApiService.getTeachers(university: university);

      if (!serverResponse.success) {
        throw Exception(
            'Failed to fetch server teachers: ${serverResponse.error}');
      }

      final serverTeachers = serverResponse.data!;
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Get all local teachers for comparison
      final db = await _database.database;

      String whereClause = 'is_active = 1';
      List<dynamic> whereArgs = [];

      if (university != null) {
        whereClause += ' AND university = ?';
        whereArgs.add(university);
      }

      final localTeachers = await db.query(
        'teachers',
        where: whereClause,
        whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      );

      // Create maps for efficient lookup by different fields (unified ID system)
      final localTeacherByUsername = <String, Map<String, dynamic>>{};
      final localTeacherById = <String, Map<String, dynamic>>{};

      for (final teacher in localTeachers) {
        final teacherId = teacher['id'] as String;
        final username = teacher['username'] as String;

        localTeacherById[teacherId] = teacher;
        localTeacherByUsername[username] = teacher;
      }

      // Process each server teacher
      for (final serverTeacher in serverTeachers) {
        try {
          debugPrint(
              '🔍 Processing server teacher: ${serverTeacher.fullName} (${serverTeacher.username}, ID: ${serverTeacher.id})');
          debugPrint(
              '📚 Available local usernames: ${localTeacherByUsername.keys.toList()}');

          // Look for existing teacher by multiple criteria (unified ID system)
          Map<String, dynamic>? localTeacher;

          // 1. First try by ID (most reliable in unified system)
          if (localTeacherById.containsKey(serverTeacher.id)) {
            localTeacher = localTeacherById[serverTeacher.id];
            debugPrint('✅ Found by ID: ${serverTeacher.id}');
          }
          // 2. Then try by username (for conflict detection/linking)
          else if (localTeacherByUsername.containsKey(serverTeacher.username)) {
            localTeacher = localTeacherByUsername[serverTeacher.username];
            debugPrint('✅ Found by username: ${serverTeacher.username}');
          } else {
            debugPrint(
                '❌ No local teacher found for server teacher: ${serverTeacher.username}');
          }

          if (localTeacher == null) {
            // New teacher from server - insert locally
            await _insertTeacherFromServer(serverTeacher);
            syncedCount++;
            debugPrint(
                '📥 Inserted new teacher from server: ${serverTeacher.fullName}');
          } else {
            // Existing teacher found
            final localTeacherId = localTeacher['id'] as String;

            // In unified ID system, check if IDs match
            if (localTeacherId == serverTeacher.id) {
              // Same teacher - check for conflicts and update
              final hasConflict =
                  await _checkForTeacherConflict(serverTeacher, localTeacher);

              if (hasConflict) {
                conflictsCount++;
                debugPrint(
                    '⚠️ Conflict detected for teacher: ${serverTeacher.fullName}');
                await _handleTeacherConflict(serverTeacher, localTeacher);
              } else {
                // No conflict - update with server data
                await _updateLocalTeacherFromServer(serverTeacher);
                syncedCount++;
                debugPrint(
                    '📥 Updated teacher from server: ${serverTeacher.fullName}');
              }
            } else {
              // Found by username but different ID - this is a potential duplicate or ID mismatch
              debugPrint(
                  '⚠️ Teacher found by username but different ID: local=${localTeacherId}, server=${serverTeacher.id}');
              debugPrint(
                  '   This shouldn\'t happen in unified ID system - skipping to avoid conflicts');
              continue;
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint(
              '❌ Error processing server teacher ${serverTeacher.fullName}: $e');
        }
      }

      debugPrint(
          '📥 Teacher pull completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return TeacherSyncResult(
        serverTeachers: serverTeachers,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Teacher pull operation failed: $e');
      rethrow;
    }
  }

  /// Check if there's a conflict between server and local teacher
  Future<bool> _checkForTeacherConflict(
      Teacher serverTeacher, Map<String, dynamic> localTeacher) async {
    // If local teacher is dirty and server teacher has been updated, it's a conflict
    final isDirty = (localTeacher['is_dirty'] as int) == 1;
    final localUpdated = DateTime.parse(localTeacher['updated_at'] as String);
    final serverUpdated = serverTeacher.updatedAt;

    // Simple conflict detection: both have been modified
    return isDirty && serverUpdated.isAfter(localUpdated);
  }

  /// Handle conflict between server and local teacher
  Future<void> _handleTeacherConflict(
      Teacher serverTeacher, Map<String, dynamic> localTeacher) async {
    debugPrint('⚠️ Handling conflict for teacher: ${serverTeacher.fullName}');

    try {
      final db = await _database.database;

      // Create conflict data
      final conflictData = {
        'local': localTeacher,
        'server': serverTeacher.toMap(),
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Update local teacher with conflict status
      await db.update(
        'teachers',
        {
          'sync_status': SyncStatus.conflict.name,
          'conflict_data': jsonEncode(conflictData),
          'last_synced_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [serverTeacher.id],
      );

      debugPrint('⚠️ Conflict recorded for teacher: ${serverTeacher.fullName}');
    } catch (e) {
      debugPrint('❌ Failed to handle teacher conflict: $e');
      rethrow;
    }
  }

  /// Insert new teacher from server into local database
  Future<void> _insertTeacherFromServer(Teacher serverTeacher) async {
    try {
      final db = await _database.database;

      // Before inserting, check if a teacher with this username already exists
      final existingTeachers = await db.query(
        'teachers',
        where: 'username = ? AND is_active = 1',
        whereArgs: [serverTeacher.username],
      );

      if (existingTeachers.isNotEmpty) {
        // Teacher with this username already exists - link them instead of inserting
        final existingTeacher = existingTeachers.first;
        final localTeacherId = existingTeacher['id'] as String;

        debugPrint(
            '🔗 Found existing teacher with username ${serverTeacher.username}, but in unified ID system this shouldn\'t happen');
        debugPrint(
            '   Local ID: $localTeacherId, Server ID: ${serverTeacher.id}');
        // In unified ID system, skip to avoid conflicts
        return;
      }

      final teacherData = serverTeacher.toMap();
      teacherData.addAll({
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_hash': _generateHash(teacherData),
        'sync_version': 1,
      });

      await db.insert('teachers', teacherData);
      debugPrint('📥 Inserted teacher from server: ${serverTeacher.fullName}');
    } catch (e) {
      debugPrint('❌ Failed to insert teacher from server: $e');
      rethrow;
    }
  }

  /// Update local teacher after successful sync to server
  Future<void> _updateLocalTeacherAfterSync(
      String localTeacherId, Teacher serverTeacher) async {
    try {
      final db = await _database.database;

      // In unified ID system, server and local use same ID
      // Update local teacher with sync metadata only
      final updateData = {
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRows = await db.update(
        'teachers',
        updateData,
        where: 'id = ?',
        whereArgs: [localTeacherId],
      );

      if (updatedRows > 0) {
        debugPrint(
            '✅ Marked local teacher as synced: ${serverTeacher.fullName} (ID: ${serverTeacher.id})');
      } else {
        debugPrint('⚠️ No local teacher found to update: $localTeacherId');
      }
    } catch (e) {
      debugPrint('❌ Failed to update local teacher after sync: $e');
      rethrow;
    }
  }

  /// Update local teacher with server data
  Future<void> _updateLocalTeacherFromServer(Teacher serverTeacher) async {
    try {
      final db = await _database.database;

      // In unified ID system, update specific fields from server data
      final updateData = {
        'username': serverTeacher.username,
        'email': serverTeacher.email,
        'full_name': serverTeacher.fullName,
        'bio': serverTeacher.bio,
        'university': serverTeacher.university,
        'department': serverTeacher.department,
        'password_hash': serverTeacher.passwordHash,
        'profile_image_path': serverTeacher.profileImagePath,
        'is_active': serverTeacher.isActive ? 1 : 0,
        'updated_at': serverTeacher.updatedAt.toIso8601String(),
        // Sync metadata
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': serverTeacher.syncVersion,
      };

      final updatedRows = await db.update(
        'teachers',
        updateData,
        where: 'id = ?',
        whereArgs: [serverTeacher.id],
      );

      if (updatedRows > 0) {
        debugPrint('📥 Updated local teacher: ${serverTeacher.fullName}');
      } else {
        debugPrint('⚠️ No local teacher found to update: ${serverTeacher.id}');
      }
    } catch (e) {
      debugPrint('❌ Failed to update local teacher: $e');
      rethrow;
    }
  }

  // =============================================================================
  // DOCUMENT SYNC OPERATIONS
  // =============================================================================

  /// Perform document sync for a specific teacher (follows course sync pattern)
  Future<DocumentSyncResult> syncDocumentsForTeacher(String teacherId) async {
    debugPrint(
        '📄 SyncManager: Starting document sync for teacher: $teacherId');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local changes to server (dirty documents)
      final pushResult = await _pushLocalDocumentsToServer(teacherId);
      syncedCount += pushResult.syncedCount;
      conflictsCount += pushResult.conflictsCount;
      errorsCount += pushResult.errorsCount;

      // Step 2: Pull server changes to local (pending documents)
      final pullResult = await _pullServerDocumentsToLocal(teacherId);
      syncedCount += pullResult.syncedCount;
      conflictsCount += pullResult.conflictsCount;
      errorsCount += pullResult.errorsCount;

      debugPrint(
          '✅ Document sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');

      return DocumentSyncResult(
        serverDocuments: pullResult.serverDocuments,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Document sync failed for teacher $teacherId: $e');
      return DocumentSyncResult(
        serverDocuments: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Push local document changes to server
  Future<DocumentSyncResult> _pushLocalDocumentsToServer(
      String teacherId) async {
    debugPrint('📤 SyncManager: Pushing local document changes to server...');

    try {
      final db = await _database.database;

      // Get all dirty documents for this teacher that are not already synced
      final dirtyDocuments = await db.query(
        'documents',
        where: 'teacher_id = ? AND is_dirty = 1 AND sync_status != ?',
        whereArgs: [teacherId, 'synced'],
      );

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      for (final documentMap in dirtyDocuments) {
        try {
          final document = Document.fromMap(documentMap);

          debugPrint(
              '📤 Pushing document: ${document.title} with ID: ${document.id}');

          // Ensure dependencies exist (teacher and optionally course)
          final serverTeacherId =
              await _ensureTeacherExistsOnServer(document.teacherId);
          if (serverTeacherId == null) {
            errorsCount++;
            debugPrint(
                '❌ Cannot sync document ${document.title}: Teacher ${document.teacherId} not found on server');
            await _markDocumentWithDependencyError(document.id,
                'Missing teacher dependency: ${document.teacherId}');
            continue;
          }

          // Check if course dependency exists (if document is linked to a course)
          if (document.courseId != null) {
            final courseExists =
                await _ensureCourseExistsOnServer(document.courseId!);
            if (!courseExists) {
              errorsCount++;
              debugPrint(
                  '❌ Cannot sync document ${document.title}: Course ${document.courseId} not found on server');
              await _markDocumentWithDependencyError(document.id,
                  'Missing course dependency: ${document.courseId}');
              continue;
            }
          }

          // Create document copy with correct server dependencies
          final documentForServer =
              document.copyWith(teacherId: serverTeacherId);

          // Push to server
          // Extract sync metadata from database map
          final syncMetadata = {
            'sync_status': documentMap['sync_status'],
            'sync_version': documentMap['sync_version'],
            'last_synced_at': documentMap['last_synced_at'],
            'is_dirty': documentMap['is_dirty'],
            'conflict_data': documentMap['conflict_data'],
            'sync_hash': documentMap['sync_hash'],
          };

          final response = await _documentApiService.pushDocumentToServer(
              documentForServer,
              syncMetadata: syncMetadata);

          if (response.success) {
            // Mark as synced locally
            await _markDocumentAsSynced(document.id, response.data!);
            syncedCount++;
            debugPrint('✅ Synced document: ${document.title}');
          } else {
            // Check if error is "ID already taken" - document exists on server
            // Check both response.error and the detailed error in statusCode 422
            bool isIdAlreadyTaken = false;

            if (response.error != null) {
              // Check main error message
              isIdAlreadyTaken =
                  response.error!.contains('already been taken') ||
                      response.error!.contains('already taken');
            }

            // For 422 status code, also check if it's specifically an ID conflict
            if (!isIdAlreadyTaken && response.statusCode == 422) {
              // This is likely a validation error where the ID already exists
              isIdAlreadyTaken = true;
            }

            if (isIdAlreadyTaken) {
              // Document already exists on server, mark as synced locally
              final db = await _database.database;
              await db.update(
                'documents',
                {
                  'is_dirty': 0,
                  'sync_status': 'synced',
                  'last_synced_at': DateTime.now().toIso8601String(),
                },
                where: 'id = ?',
                whereArgs: [document.id],
              );
              syncedCount++;
              debugPrint(
                  '✅ Document already exists on server, marked as synced locally: ${document.title}');
            } else {
              errorsCount++;
              debugPrint(
                  '❌ Failed to push document: ${document.title} - ${response.error}');
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint('❌ Error processing document ${documentMap['id']}: $e');
        }
      }

      debugPrint(
          '📤 Push completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return DocumentSyncResult(
        serverDocuments: [],
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Push operation failed: $e');
      rethrow;
    }
  }

  /// Pull server document changes to local
  Future<DocumentSyncResult> _pullServerDocumentsToLocal(
      String teacherId) async {
    debugPrint('📥 SyncManager: Pulling server document changes to local...');

    try {
      // Optimize: Only fetch documents that need syncing (pending status)
      final serverResponse = await _documentApiService.getDocumentsByTeacher(
        teacherId,
        onlyPendingSync: true, // Only pull data that needs syncing
      );

      if (!serverResponse.success) {
        throw Exception(
            'Failed to fetch server documents: ${serverResponse.error}');
      }

      final serverDocuments = serverResponse.data!;
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Get all local documents for comparison
      final db = await _database.database;
      final localDocuments = await db.query(
        'documents',
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      // Map by ID for proper matching (unified ID system)
      final localDocumentById = <String, Map<String, dynamic>>{};
      final localDocumentsByFingerprint = <String, Map<String, dynamic>>{};

      for (final document in localDocuments) {
        final documentId = document['id'] as String;
        final fingerprint =
            '${document['title']}_${document['teacher_id']}_${document['type']}';

        localDocumentById[documentId] = document;
        localDocumentsByFingerprint[fingerprint] = document;
      }

      // Process each server document
      for (final serverDocument in serverDocuments) {
        try {
          final localDocument = localDocumentById[serverDocument.id];

          if (localDocument == null) {
            // Check if this might be a duplicate by content fingerprint
            final serverFingerprint =
                '${serverDocument.title}_${serverDocument.teacherId}_${serverDocument.type.name}';
            final duplicateLocalDocument =
                localDocumentsByFingerprint[serverFingerprint];

            if (duplicateLocalDocument != null) {
              debugPrint(
                  '🔗 Found matching local document by fingerprint, but different ID: ${serverDocument.title}');
              debugPrint(
                  '   Local ID: ${duplicateLocalDocument['id']}, Server ID: ${serverDocument.id}');
              continue; // Skip to avoid duplicates
            } else {
              // Truly new document from server - insert locally
              await _insertDocumentFromServer(serverDocument);
              syncedCount++;
              debugPrint(
                  '📥 Inserted new document from server: ${serverDocument.title}');
            }
          } else {
            // Existing document - check for conflicts and update
            final hasConflict =
                await _checkForDocumentConflict(serverDocument, localDocument);

            if (hasConflict) {
              conflictsCount++;
              debugPrint(
                  '⚠️ Conflict detected for document: ${serverDocument.title}');
              await _handleDocumentConflict(serverDocument, localDocument);
            } else {
              // No conflict - check if update is needed
              final needsUpdate =
                  await _documentNeedsUpdate(serverDocument, localDocument);

              if (needsUpdate) {
                await _updateLocalDocumentFromServer(serverDocument);
                await _markServerDocumentAsSynced(serverDocument.id);
                syncedCount++;
                debugPrint(
                    '📥 Updated document from server: ${serverDocument.title}');
              } else {
                // Check if server has pending status and needs sync completion
                if (await _hasServerDocumentPendingStatus(serverDocument.id)) {
                  await _markServerDocumentAsSynced(serverDocument.id);
                  debugPrint(
                      '🔄 Marked server document as synced: ${serverDocument.title}');
                } else {
                  debugPrint(
                      '⏭️ Document already up to date: ${serverDocument.title}');
                }
              }
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint(
              '❌ Error processing server document ${serverDocument.title}: $e');
        }
      }

      debugPrint(
          '📥 Pull completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return DocumentSyncResult(
        serverDocuments: serverDocuments,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Pull operation failed: $e');
      rethrow;
    }
  }

  // =============================================================================
  // DOCUMENT SYNC HELPER METHODS
  // =============================================================================

  /// Check if there's a conflict between server and local document
  Future<bool> _checkForDocumentConflict(
      Document serverDocument, Map<String, dynamic> localDocument) async {
    final isDirty = (localDocument['is_dirty'] as int) == 1;
    final localUpdated = DateTime.parse(localDocument['updated_at'] as String);
    final serverUpdated = serverDocument.updatedAt;

    return isDirty && serverUpdated.isAfter(localUpdated);
  }

  /// Check if local document needs to be updated with server data
  Future<bool> _documentNeedsUpdate(
      Document serverDocument, Map<String, dynamic> localDocument) async {
    final isDirty = (localDocument['is_dirty'] as int) == 1;
    if (isDirty) return false;

    final hasDataDifferences =
        await _hasRealDocumentDataDifferences(serverDocument, localDocument);
    if (hasDataDifferences) {
      debugPrint(
          '🔍 Document data differences found, update needed for: ${serverDocument.title}');
      return true;
    }

    final localUpdated = DateTime.parse(localDocument['updated_at'] as String);
    final serverUpdated = serverDocument.updatedAt;

    if (serverUpdated.isAfter(localUpdated)) {
      debugPrint(
          '⏰ Server document timestamp newer, update needed for: ${serverDocument.title}');
      return true;
    }

    return false;
  }

  /// Check if there are real data differences between server and local document
  Future<bool> _hasRealDocumentDataDifferences(
      Document serverDocument, Map<String, dynamic> localDocument) async {
    final localTitle = localDocument['title'] as String?;
    final localDescription = localDocument['description'] as String?;
    final localType = localDocument['type'] as String?;
    final localCategory = localDocument['category'] as String?;
    final localPublicationStatus =
        localDocument['publication_status'] as String?;

    final hasDifferences = serverDocument.title != localTitle ||
        serverDocument.description != localDescription ||
        serverDocument.type.name != localType ||
        serverDocument.category.name != localCategory ||
        serverDocument.publicationStatus.name != localPublicationStatus;

    if (hasDifferences) {
      debugPrint('📊 Document data differences detected:');
      debugPrint('   Title: "${serverDocument.title}" vs "$localTitle"');
      debugPrint(
          '   Description: "${serverDocument.description}" vs "$localDescription"');
      debugPrint('   Type: ${serverDocument.type} vs $localType');
      debugPrint(
          '   Status: ${serverDocument.publicationStatus} vs $localPublicationStatus');
    }

    return hasDifferences;
  }

  /// Handle conflict between server and local document with timestamp-based resolution
  Future<void> _handleDocumentConflict(
      Document serverDocument, Map<String, dynamic> localDocument) async {
    debugPrint('⚠️ Handling document conflict for: ${serverDocument.title}');

    try {
      final localUpdated =
          DateTime.parse(localDocument['updated_at'] as String);
      final serverUpdated = serverDocument.updatedAt;

      debugPrint('🕐 Document conflict timestamps:');
      debugPrint('   Local:  $localUpdated');
      debugPrint('   Server: $serverUpdated');

      final hasRealDifferences =
          await _hasRealDocumentDataDifferences(serverDocument, localDocument);

      if (!hasRealDifferences) {
        debugPrint(
            '✅ No real document data differences found, updating to synced status');
        await _markDocumentAsSynced(serverDocument.id, serverDocument);
        return;
      }

      if (serverUpdated.isAfter(localUpdated)) {
        debugPrint(
            '🔥 Server document version is newer - applying server changes');
        await _updateLocalDocumentFromServer(serverDocument);
        await _markDocumentAsSynced(serverDocument.id, serverDocument);
        debugPrint(
            '✅ Document conflict resolved: Server version applied (newer)');
      } else if (localUpdated.isAfter(serverUpdated)) {
        debugPrint(
            '🔥 Local document version is newer - pushing local changes to server');
        await _pushLocalDocumentVersionToServer(
            serverDocument.id, localDocument);
        debugPrint(
            '✅ Document conflict resolved: Local version pushed to server (newer)');
      } else {
        debugPrint('⚠️ Same timestamps - defaulting to server version');
        await _updateLocalDocumentFromServer(serverDocument);
        await _markDocumentAsSynced(serverDocument.id, serverDocument);
        debugPrint(
            '✅ Document conflict resolved: Server version applied (same timestamp)');
      }
    } catch (e) {
      debugPrint('❌ Failed to handle document conflict: $e');
      await _markDocumentAsConflicted(
          serverDocument, localDocument, 'Automatic resolution failed: $e');
      rethrow;
    }
  }

  /// Mark document as synced after successful sync
  Future<void> _markDocumentAsSynced(
      String documentId, Document serverDocument) async {
    final db = await _database.database;

    await db.update(
      'documents',
      {
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1, // Reset to 1 after successful sync
        'conflict_data': null, // Clear any previous conflict data
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );

    debugPrint('✅ Document marked as synced: $documentId');
  }

  /// Mark document with dependency error for later retry
  Future<void> _markDocumentWithDependencyError(
      String documentId, String error) async {
    try {
      final db = await _database.database;
      await db.update(
        'documents',
        {
          'sync_status': SyncStatus.error.name,
          'conflict_data':
              '{"error": "$error", "type": "dependency_error"}', // Store error in conflict_data
          'last_synced_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [documentId],
      );
      debugPrint(
          '🚨 Marked document with dependency error: $documentId - $error');
    } catch (e) {
      debugPrint('❌ Failed to mark document with dependency error: $e');
    }
  }

  /// Ensure course exists on server and return true if exists
  Future<bool> _ensureCourseExistsOnServer(String courseId) async {
    try {
      debugPrint('🔍 Checking if course exists on server: $courseId');

      // Get course from local database
      final db = await _database.database;
      final localCourseResult = await db.query(
        'courses',
        where: 'id = ?',
        whereArgs: [courseId],
      );

      if (localCourseResult.isEmpty) {
        debugPrint('❌ Course not found locally: $courseId');
        return false;
      }

      final localCourse = localCourseResult.first;

      // Check if course is already synced
      final syncStatus = localCourse['sync_status'] as String?;
      final isDirty = (localCourse['is_dirty'] as int?) == 1;

      if (syncStatus == 'synced' && !isDirty) {
        debugPrint('✅ Course already synced: $courseId');
        return true;
      }

      // If course is not synced, try to push it first
      final course = Course.fromMap(localCourse);
      final response = await _courseApiService.pushCourseToServer(course);

      if (response.success) {
        await _markCourseAsSynced(courseId, response.data!);
        debugPrint('✅ Course synced to server: $courseId');
        return true;
      } else {
        debugPrint(
            '❌ Failed to sync course to server: $courseId - ${response.error}');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error checking course on server: $e');
      return false;
    }
  }

  /// Insert new document from server into local database
  Future<void> _insertDocumentFromServer(Document serverDocument) async {
    try {
      final db = await _database.database;

      final documentData = serverDocument.toMap();
      documentData.addAll({
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_hash': _generateHash(documentData),
        'sync_version': 1,
      });

      await db.insert('documents', documentData);
      debugPrint('📥 Inserted document from server: ${serverDocument.title}');
    } catch (e) {
      debugPrint('❌ Failed to insert document from server: $e');
      rethrow;
    }
  }

  /// Update local document with server data
  Future<void> _updateLocalDocumentFromServer(Document serverDocument) async {
    try {
      final db = await _database.database;

      // In unified ID system, local and server use same ID
      final localDocumentId = serverDocument.id;

      // Update only necessary fields, preserving local ID
      final updateData = {
        'title': serverDocument.title,
        'description': serverDocument.description,
        'type': serverDocument.type.name,
        'category': serverDocument.category.name,
        'publication_status': serverDocument.publicationStatus.name,
        'folder_id': serverDocument.folderId,
        'course_id': serverDocument.courseId,
        'teacher_id': serverDocument.teacherId,
        'file_path': serverDocument.filePath,
        'original_file_name': serverDocument.originalFileName,
        'file_size': serverDocument.fileSize,
        'mime_type': serverDocument.mimeType,
        'is_created_in_app': serverDocument.isCreatedInApp ? 1 : 0,
        'access_level': serverDocument.accessLevel.name,
        'payment_amount': serverDocument.paymentAmount,
        'payment_currency': serverDocument.paymentCurrency,
        'published_at': serverDocument.publishedAt?.toIso8601String(),
        'required_course_ids': serverDocument.requiredCourseIds.join(','),
        'required_document_ids': serverDocument.requiredDocumentIds.join(','),
        'minimum_grade': serverDocument.minimumGrade,
        'allowed_student_ids': serverDocument.allowedStudentIds.join(','),
        'download_count': serverDocument.downloadCount,
        'view_count': serverDocument.viewCount,
        'questions': serverDocument.questions != null
            ? jsonEncode(serverDocument.questions!
                .map((q) => {
                      'id': q.id,
                      'order': q.order,
                      'type': q.type.name,
                      'question': q.question,
                      'options': q.options,
                      'required': q.required,
                      'correct_answer': q.correctAnswer,
                      'points': q.points,
                    })
                .toList())
            : null,
        'metadata': serverDocument.metadata != null
            ? jsonEncode(serverDocument.metadata!)
            : null,
        'allow_student_submissions':
            serverDocument.allowStudentSubmissions != null
                ? (serverDocument.allowStudentSubmissions! ? 1 : 0)
                : null,
        'submission_deadline':
            serverDocument.submissionDeadline?.toIso8601String(),
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1,
        'updated_at': serverDocument.updatedAt.toIso8601String(),
      };

      final updatedRows = await db.update(
        'documents',
        updateData,
        where: 'id = ?',
        whereArgs: [localDocumentId],
      );

      if (updatedRows > 0) {
        debugPrint(
            '✅ Updated local document with server data: ${serverDocument.title}');
      } else {
        debugPrint('⚠️ No local document found to update: $localDocumentId');
      }
    } catch (e) {
      debugPrint('❌ Failed to update local document from server: $e');
      rethrow;
    }
  }

  /// Mark server document as synced (update server sync status)
  Future<void> _markServerDocumentAsSynced(String documentId) async {
    try {
      debugPrint(
          '📡 Updating server sync status to synced for document: $documentId');

      // Use the bulk sync API to mark this document as synced on the server
      final response = await _documentApiService.bulkSyncDocuments(
        documentIds: [documentId],
        operation: 'mark_synced',
      );

      if (response.success) {
        debugPrint('✅ Server document marked as synced: $documentId');
      } else {
        debugPrint(
            '❌ Failed to mark server document as synced: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Error updating server sync status: $e');
      // Don't rethrow - local update succeeded, server sync status is less critical
    }
  }

  /// Check if server document has pending sync status
  /// Since we fetch only pending documents (onlyPendingSync: true),
  /// any document that reaches this point has pending status on the server
  Future<bool> _hasServerDocumentPendingStatus(String documentId) async {
    // Since we only pull documents with pending sync status,
    // any document that reaches this point has pending status
    debugPrint('🔍 Document $documentId was fetched with pending status');
    return true;
  }

  /// Push local document version to server (newer local data wins)
  Future<void> _pushLocalDocumentVersionToServer(
      String documentId, Map<String, dynamic> localDocument) async {
    try {
      // Convert local document map to Document object
      final localDocumentObj = Document.fromMap(localDocument);

      debugPrint(
          '📤 Pushing newer local version to server: ${localDocumentObj.title}');

      // Extract sync metadata from database map
      final syncMetadata = {
        'sync_status': localDocument['sync_status'],
        'sync_version': localDocument['sync_version'],
        'last_synced_at': localDocument['last_synced_at'],
        'is_dirty': localDocument['is_dirty'],
        'conflict_data': localDocument['conflict_data'],
        'sync_hash': localDocument['sync_hash'],
      };

      // Push to server using the existing push logic with sync metadata
      final response = await _documentApiService
          .updateDocument(localDocumentObj, syncMetadata: syncMetadata);

      if (response.success) {
        // Update local sync metadata to mark as synced
        final db = await _database.database;
        await db.update(
          'documents',
          {
            'is_dirty': 0,
            'sync_status': SyncStatus.synced.name,
            'last_synced_at': DateTime.now().toIso8601String(),
            'conflict_data': null,
          },
          where: 'id = ?',
          whereArgs: [documentId],
        );

        debugPrint(
            '✅ Local document version successfully pushed and synced: $documentId');
      } else {
        throw Exception('Failed to push local version: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Failed to push local document version to server: $e');
      rethrow;
    }
  }

  /// Mark document as conflicted (fallback for failed automatic resolution)
  Future<void> _markDocumentAsConflicted(Document serverDocument,
      Map<String, dynamic> localDocument, String reason) async {
    final db = await _database.database;

    final conflictData = {
      'local': localDocument,
      'server': serverDocument.toMap(),
      'timestamp': DateTime.now().toIso8601String(),
      'reason': reason,
    };

    await db.update(
      'documents',
      {
        'sync_status': SyncStatus.conflict.name,
        'conflict_data': jsonEncode(conflictData),
        'last_synced_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [serverDocument.id],
    );

    debugPrint(
        '⚠️ Document marked as conflicted: ${serverDocument.title} - $reason');
  }

  // =============================================================================
  // ASSIGNMENT SYNC OPERATIONS
  // =============================================================================

  /// Perform assignment sync for a specific teacher (follows course/document sync pattern)
  Future<AssignmentSyncResult> syncAssignmentsForTeacher(String teacherId) async {
    debugPrint(
        '📋 SyncManager: Starting assignment sync for teacher: $teacherId');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local changes to server (dirty assignments)
      final pushResult = await _pushLocalAssignmentsToServer(teacherId);
      syncedCount += pushResult.syncedCount;
      conflictsCount += pushResult.conflictsCount;
      errorsCount += pushResult.errorsCount;

      // Step 2: Pull server changes to local (pending assignments)
      final pullResult = await _pullServerAssignmentsToLocal(teacherId);
      syncedCount += pullResult.syncedCount;
      conflictsCount += pullResult.conflictsCount;
      errorsCount += pullResult.errorsCount;

      debugPrint(
          '✅ Assignment sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');

      return AssignmentSyncResult(
        serverAssignments: pullResult.serverAssignments,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Assignment sync failed for teacher $teacherId: $e');
      return AssignmentSyncResult(
        serverAssignments: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Push local assignment changes to server
  Future<AssignmentSyncResult> _pushLocalAssignmentsToServer(
      String teacherId) async {
    debugPrint('📤 SyncManager: Pushing local assignment changes to server...');

    try {
      final db = await _database.database;

      // Get all dirty assignments for this teacher that are not already synced
      final dirtyAssignments = await db.query(
        'assignments',
        where: 'teacher_id = ? AND is_dirty = 1 AND sync_status != ?',
        whereArgs: [teacherId, 'synced'],
      );

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      for (final assignmentMap in dirtyAssignments) {
        try {
          final assignment = Assignment.fromMap(assignmentMap);

          debugPrint(
              '📤 Pushing assignment: ${assignment.title} with ID: ${assignment.id}');

          // Ensure dependencies exist (teacher and course)
          final serverTeacherId =
              await _ensureTeacherExistsOnServer(assignment.teacherId);
          if (serverTeacherId == null) {
            errorsCount++;
            debugPrint(
                '❌ Cannot sync assignment ${assignment.title}: Teacher ${assignment.teacherId} not found on server');
            await _markAssignmentWithDependencyError(assignment.id,
                'Missing teacher dependency: ${assignment.teacherId}');
            continue;
          }

          // Check if course dependency exists
          final courseExists =
              await _ensureCourseExistsOnServer(assignment.courseId);
          if (!courseExists) {
            errorsCount++;
            debugPrint(
                '❌ Cannot sync assignment ${assignment.title}: Course ${assignment.courseId} not found on server');
            await _markAssignmentWithDependencyError(assignment.id,
                'Missing course dependency: ${assignment.courseId}');
            continue;
          }

          // Create assignment copy with correct server dependencies
          final assignmentForServer =
              assignment.copyWith(teacherId: serverTeacherId);

          // Push to server
          // Extract sync metadata from database map
          final syncMetadata = {
            'sync_status': assignmentMap['sync_status'],
            'sync_version': assignmentMap['sync_version'],
            'last_synced_at': assignmentMap['last_synced_at'],
            'is_dirty': assignmentMap['is_dirty'],
            'conflict_data': assignmentMap['conflict_data'],
            'sync_hash': assignmentMap['sync_hash'],
          };

          final response = await _assignmentApiService.pushAssignmentToServer(
              assignmentForServer,
              syncMetadata: syncMetadata);

          if (response.success) {
            // Mark as synced locally
            await _markAssignmentAsSynced(assignment.id, response.data!);
            syncedCount++;
            debugPrint('✅ Synced assignment: ${assignment.title}');
          } else {
            // Check if error is "ID already taken" - assignment exists on server
            bool isIdAlreadyTaken = false;

            if (response.error != null) {
              isIdAlreadyTaken =
                  response.error!.contains('already been taken') ||
                      response.error!.contains('already taken');
            }

            if (!isIdAlreadyTaken && response.statusCode == 422) {
              isIdAlreadyTaken = true;
            }

            if (isIdAlreadyTaken) {
              // Assignment already exists on server, mark as synced locally
              final db = await _database.database;
              await db.update(
                'assignments',
                {
                  'is_dirty': 0,
                  'sync_status': 'synced',
                  'last_synced_at': DateTime.now().toIso8601String(),
                },
                where: 'id = ?',
                whereArgs: [assignment.id],
              );
              syncedCount++;
              debugPrint(
                  '✅ Assignment already exists on server, marked as synced locally: ${assignment.title}');
            } else {
              errorsCount++;
              debugPrint(
                  '❌ Failed to push assignment: ${assignment.title} - ${response.error}');
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint('❌ Error processing assignment ${assignmentMap['id']}: $e');
        }
      }

      debugPrint(
          '📤 Push completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return AssignmentSyncResult(
        serverAssignments: [],
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Push operation failed: $e');
      rethrow;
    }
  }

  /// Pull server assignment changes to local
  Future<AssignmentSyncResult> _pullServerAssignmentsToLocal(
      String teacherId) async {
    debugPrint('📥 SyncManager: Pulling server assignment changes to local...');

    try {
      // Optimize: Only fetch assignments that need syncing (pending status)
      final serverResponse = await _assignmentApiService.getAssignmentsByTeacher(
        teacherId,
        onlyPendingSync: true, // Only pull data that needs syncing
      );

      if (!serverResponse.success) {
        throw Exception(
            'Failed to fetch server assignments: ${serverResponse.error}');
      }

      final serverAssignments = serverResponse.data!;
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Get all local assignments for comparison
      final db = await _database.database;
      final localAssignments = await db.query(
        'assignments',
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      // Map by ID for proper matching (unified ID system)
      final localAssignmentById = <String, Map<String, dynamic>>{};

      for (final assignment in localAssignments) {
        final assignmentId = assignment['id'] as String;
        localAssignmentById[assignmentId] = assignment;
      }

      // Process each server assignment
      for (final serverAssignment in serverAssignments) {
        try {
          final localAssignment = localAssignmentById[serverAssignment.id];

          if (localAssignment == null) {
            // New assignment from server - insert locally
            await _insertAssignmentFromServer(serverAssignment);
            syncedCount++;
            debugPrint(
                '📥 Inserted new assignment from server: ${serverAssignment.title}');
          } else {
            // Existing assignment - check for conflicts and update
            final hasConflict =
                await _checkForAssignmentConflict(serverAssignment, localAssignment);

            if (hasConflict) {
              conflictsCount++;
              debugPrint(
                  '⚠️ Conflict detected for assignment: ${serverAssignment.title}');
              await _handleAssignmentConflict(serverAssignment, localAssignment);
            } else {
              // No conflict - check if update is needed
              final needsUpdate =
                  await _assignmentNeedsUpdate(serverAssignment, localAssignment);

              if (needsUpdate) {
                await _updateLocalAssignmentFromServer(serverAssignment);
                syncedCount++;
                debugPrint(
                    '📥 Updated assignment from server: ${serverAssignment.title}');
              } else {
                debugPrint(
                    '⏭️ Assignment already up to date: ${serverAssignment.title}');
              }
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint(
              '❌ Error processing server assignment ${serverAssignment.title}: $e');
        }
      }

      debugPrint(
          '📥 Pull completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');
      return AssignmentSyncResult(
        serverAssignments: serverAssignments,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Pull operation failed: $e');
      rethrow;
    }
  }

  /// Mark assignment with dependency error for retry
  Future<void> _markAssignmentWithDependencyError(
      String assignmentId, String error) async {
    final db = await _database.database;

    await db.update(
      'assignments',
      {
        'sync_status': SyncStatus.error.name,
        'last_error': error,
        'retry_count': 0, // Will retry in next sync cycle
      },
      where: 'id = ?',
      whereArgs: [assignmentId],
    );

    debugPrint('⚠️ Assignment marked with dependency error: $assignmentId - $error');
  }

  /// Mark assignment as synced
  Future<void> _markAssignmentAsSynced(String assignmentId, Assignment serverAssignment) async {
    final db = await _database.database;

    await db.update(
      'assignments',
      {
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1,
        'conflict_data': null,
      },
      where: 'id = ?',
      whereArgs: [assignmentId],
    );

    debugPrint('✅ Assignment marked as synced: $assignmentId');
  }

  /// Check if there's a conflict between server and local assignment
  Future<bool> _checkForAssignmentConflict(
      Assignment serverAssignment, Map<String, dynamic> localAssignment) async {
    final isDirty = (localAssignment['is_dirty'] as int) == 1;
    final localUpdated = DateTime.parse(localAssignment['updated_at'] as String);
    final serverUpdated = serverAssignment.updatedAt;

    return isDirty && serverUpdated.isAfter(localUpdated);
  }

  /// Check if local assignment needs to be updated with server data
  Future<bool> _assignmentNeedsUpdate(
      Assignment serverAssignment, Map<String, dynamic> localAssignment) async {
    final isDirty = (localAssignment['is_dirty'] as int) == 1;
    if (isDirty) return false;

    final hasDataDifferences =
        await _hasRealAssignmentDataDifferences(serverAssignment, localAssignment);
    if (hasDataDifferences) {
      debugPrint(
          '🔍 Assignment data differences found, update needed for: ${serverAssignment.title}');
      return true;
    }

    final localUpdated = DateTime.parse(localAssignment['updated_at'] as String);
    final serverUpdated = serverAssignment.updatedAt;

    if (serverUpdated.isAfter(localUpdated)) {
      debugPrint(
          '⏰ Server assignment timestamp newer, update needed for: ${serverAssignment.title}');
      return true;
    }

    return false;
  }

  /// Check if there are real data differences between server and local assignment
  Future<bool> _hasRealAssignmentDataDifferences(
      Assignment serverAssignment, Map<String, dynamic> localAssignment) async {
    final localTitle = localAssignment['title'] as String?;
    final localDescription = localAssignment['description'] as String?;
    final localType = localAssignment['type'] as String?;
    final localStatus = localAssignment['status'] as String?;
    final localMaxPoints = (localAssignment['max_points'] as num?)?.toDouble();

    final hasDifferences = serverAssignment.title != localTitle ||
        serverAssignment.description != localDescription ||
        serverAssignment.type.name != localType ||
        serverAssignment.status.name != localStatus ||
        serverAssignment.maxPoints != localMaxPoints;

    if (hasDifferences) {
      debugPrint('📊 Assignment data differences detected:');
      debugPrint('   Title: "${serverAssignment.title}" vs "$localTitle"');
      debugPrint(
          '   Description: "${serverAssignment.description}" vs "$localDescription"');
      debugPrint('   Type: ${serverAssignment.type} vs $localType');
      debugPrint('   Status: ${serverAssignment.status} vs $localStatus');
    }

    return hasDifferences;
  }

  /// Handle conflict between server and local assignment with timestamp-based resolution
  Future<void> _handleAssignmentConflict(
      Assignment serverAssignment, Map<String, dynamic> localAssignment) async {
    debugPrint('⚠️ Handling assignment conflict for: ${serverAssignment.title}');

    try {
      final localUpdated =
          DateTime.parse(localAssignment['updated_at'] as String);
      final serverUpdated = serverAssignment.updatedAt;

      debugPrint('🕐 Assignment conflict timestamps:');
      debugPrint('   Local:  $localUpdated');
      debugPrint('   Server: $serverUpdated');

      final hasRealDifferences =
          await _hasRealAssignmentDataDifferences(serverAssignment, localAssignment);

      if (!hasRealDifferences) {
        debugPrint(
            '✅ No real assignment data differences found, updating to synced status');
        await _markAssignmentAsSynced(serverAssignment.id, serverAssignment);
        return;
      }

      if (serverUpdated.isAfter(localUpdated)) {
        debugPrint(
            '🔥 Server assignment version is newer - applying server changes');
        await _updateLocalAssignmentFromServer(serverAssignment);
        await _markAssignmentAsSynced(serverAssignment.id, serverAssignment);
        debugPrint(
            '✅ Assignment conflict resolved: Server version applied (newer)');
      } else if (localUpdated.isAfter(serverUpdated)) {
        debugPrint(
            '🔥 Local assignment version is newer - pushing local changes to server');
        await _pushLocalAssignmentVersionToServer(
            serverAssignment.id, localAssignment);
        debugPrint(
            '✅ Assignment conflict resolved: Local version pushed to server (newer)');
      } else {
        debugPrint('⚠️ Same timestamps - defaulting to server version');
        await _updateLocalAssignmentFromServer(serverAssignment);
        await _markAssignmentAsSynced(serverAssignment.id, serverAssignment);
        debugPrint(
            '✅ Assignment conflict resolved: Server version applied (same timestamp)');
      }
    } catch (e) {
      debugPrint('❌ Failed to handle assignment conflict: $e');
      await _markAssignmentAsConflicted(
          serverAssignment, localAssignment, 'Automatic resolution failed: $e');
      rethrow;
    }
  }

  /// Push local assignment version to server (newer local data wins)
  Future<void> _pushLocalAssignmentVersionToServer(
      String assignmentId, Map<String, dynamic> localAssignment) async {
    try {
      final localAssignmentObj = Assignment.fromMap(localAssignment);

      debugPrint(
          '📤 Pushing newer local assignment version to server: ${localAssignmentObj.title}');

      final response = await _assignmentApiService.updateAssignment(localAssignmentObj);

      if (response.success) {
        final db = await _database.database;
        await db.update(
          'assignments',
          {
            'is_dirty': 0,
            'sync_status': SyncStatus.synced.name,
            'last_synced_at': DateTime.now().toIso8601String(),
            'conflict_data': null,
          },
          where: 'id = ?',
          whereArgs: [assignmentId],
        );

        debugPrint('✅ Local assignment version successfully pushed and synced: $assignmentId');
      } else {
        throw Exception('Failed to push local assignment version: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Failed to push local assignment version to server: $e');
      rethrow;
    }
  }

  /// Insert new assignment from server into local database
  Future<void> _insertAssignmentFromServer(Assignment serverAssignment) async {
    try {
      final db = await _database.database;

      final assignmentData = serverAssignment.toMap();
      assignmentData.addAll({
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_hash': _generateHash(assignmentData),
        'sync_version': 1,
      });

      await db.insert('assignments', assignmentData);
      debugPrint('📥 Inserted assignment from server: ${serverAssignment.title}');
    } catch (e) {
      debugPrint('❌ Failed to insert assignment from server: $e');
      rethrow;
    }
  }

  /// Update local assignment with server data
  Future<void> _updateLocalAssignmentFromServer(Assignment serverAssignment) async {
    try {
      final db = await _database.database;

      final updateData = serverAssignment.toMap();
      updateData.addAll({
        'is_dirty': 0,
        'sync_status': SyncStatus.synced.name,
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_hash': _generateHash(serverAssignment.toMap()),
        'sync_version': 1,
      });

      await db.update(
        'assignments',
        updateData,
        where: 'id = ?',
        whereArgs: [serverAssignment.id],
      );

      debugPrint('✅ Updated assignment from server: ${serverAssignment.title}');
    } catch (e) {
      debugPrint('❌ Failed to update assignment from server: $e');
      rethrow;
    }
  }

  /// Mark assignment as conflicted (fallback for failed automatic resolution)
  Future<void> _markAssignmentAsConflicted(Assignment serverAssignment,
      Map<String, dynamic> localAssignment, String reason) async {
    final db = await _database.database;

    final conflictData = {
      'local': localAssignment,
      'server': serverAssignment.toMap(),
      'timestamp': DateTime.now().toIso8601String(),
      'reason': reason,
    };

    await db.update(
      'assignments',
      {
        'sync_status': SyncStatus.conflict.name,
        'conflict_data': jsonEncode(conflictData),
        'last_synced_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [serverAssignment.id],
    );

    debugPrint(
        '⚠️ Assignment marked as conflicted: ${serverAssignment.title} - $reason');
  }

  // =============================================================================
  // SCHEDULE SYNC OPERATIONS
  // =============================================================================

  /// Perform schedule sync for a specific teacher (follows document sync pattern)
  Future<ScheduleSyncResult> syncSchedulesForTeacher(String teacherId) async {
    debugPrint(
        '📅 SyncManager: Starting schedule sync for teacher: $teacherId');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local changes to server (dirty schedules)
      final pushResult = await _pushLocalSchedulesToServer(teacherId);
      syncedCount += pushResult.syncedCount;
      conflictsCount += pushResult.conflictsCount;
      errorsCount += pushResult.errorsCount;

      // Step 2: Pull server changes to local (pending schedules)
      final pullResult = await _pullServerSchedulesToLocal(teacherId);
      syncedCount += pullResult.syncedCount;
      conflictsCount += pullResult.conflictsCount;
      errorsCount += pullResult.errorsCount;

      debugPrint(
          '✅ SyncManager: Schedule sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');

      return ScheduleSyncResult(
        serverSchedules: pullResult.serverSchedules,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ SyncManager: Schedule sync failed: $e');
      return ScheduleSyncResult(
        serverSchedules: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Push local schedule changes to server
  Future<ScheduleSyncResult> _pushLocalSchedulesToServer(
      String teacherId) async {
    debugPrint('📤 SyncManager: Pushing local schedule changes to server...');

    try {
      final db = await _database.database;

      // Get all dirty schedules for this teacher that are not already synced
      final dirtySchedules = await db.query(
        'schedules',
        where: 'teacher_id = ? AND is_dirty = 1 AND sync_status != ?',
        whereArgs: [teacherId, 'synced'],
      );

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      debugPrint(
          '📤 Found ${dirtySchedules.length} dirty schedules to push for teacher $teacherId');

      for (final scheduleMap in dirtySchedules) {
        try {
          final schedule = Schedule.fromMap(scheduleMap);

          // Skip if already synced and not dirty
          if ((scheduleMap['is_dirty'] as int) == 0) {
            debugPrint(
                '⏭️ Skipping already synced schedule: ${schedule.title}');
            continue;
          }

          debugPrint(
              '📤 Pushing schedule: ${schedule.title} with ID: ${schedule.id}');

          // Ensure teacher exists on server for foreign key constraints
          final serverTeacherId =
              await _ensureTeacherExistsOnServer(schedule.teacherId);
          if (serverTeacherId == null) {
            errorsCount++;
            debugPrint(
                '❌ Cannot sync schedule ${schedule.title}: Teacher ${schedule.teacherId} not found on server');

            // Mark schedule with dependency error for later retry
            await _markScheduleWithDependencyError(schedule.id,
                'Missing teacher dependency: ${schedule.teacherId}');
            continue;
          }

          // Create a schedule copy with the correct server teacher ID for API submission
          final scheduleForServer =
              schedule.copyWith(teacherId: serverTeacherId);

          // Push to server
          // Extract sync metadata from database map
          final syncMetadata = {
            'sync_status': scheduleMap['sync_status'],
            'sync_version': scheduleMap['sync_version'],
            'last_synced_at': scheduleMap['last_synced_at'],
            'is_dirty': scheduleMap['is_dirty'],
            'conflict_data': scheduleMap['conflict_data'],
            'sync_hash': scheduleMap['sync_hash'],
          };

          final response = await _scheduleApiService.pushScheduleToServer(
              scheduleForServer,
              syncMetadata: syncMetadata);

          if (response.success) {
            // Mark as synced locally
            await _markScheduleAsSynced(schedule.id, response.data!);
            syncedCount++;
            debugPrint('✅ Synced schedule: ${schedule.title}');
          } else {
            // Check if error is "ID already taken" - schedule exists on server
            final errorMsg = response.error?.toLowerCase() ?? '';
            bool isIdAlreadyTaken = false;

            if (errorMsg.contains('already exists') ||
                errorMsg.contains('duplicate') ||
                errorMsg.contains('unique constraint') ||
                errorMsg.contains('validation') ||
                response.error?.contains('422') == true) {
              // This is likely a validation error where the ID already exists
              isIdAlreadyTaken = true;
            }

            if (isIdAlreadyTaken) {
              // Schedule already exists on server, mark as synced locally
              final db = await _database.database;
              await db.update(
                'schedules',
                {
                  'is_dirty': 0,
                  'sync_status': 'synced',
                  'last_synced_at': DateTime.now().toIso8601String(),
                },
                where: 'id = ?',
                whereArgs: [schedule.id],
              );
              syncedCount++;
              debugPrint(
                  '✅ Schedule already exists on server, marked as synced locally: ${schedule.title}');
            } else {
              errorsCount++;
              debugPrint(
                  '❌ Failed to push schedule: ${schedule.title} - ${response.error}');
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint('❌ Error processing schedule ${scheduleMap['id']}: $e');
        }
      }

      debugPrint(
          '📤 Schedule push completed - Synced: $syncedCount, Errors: $errorsCount');

      return ScheduleSyncResult(
        serverSchedules: [],
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Failed to push local schedules: $e');
      return ScheduleSyncResult(
        serverSchedules: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Pull server schedule changes to local
  Future<ScheduleSyncResult> _pullServerSchedulesToLocal(
      String teacherId) async {
    debugPrint('📥 SyncManager: Pulling server schedule changes to local...');

    try {
      // Optimize: Only fetch schedules that need syncing (pending status)
      final serverResponse = await _scheduleApiService.getSchedulesByTeacher(
        teacherId,
        onlyPendingSync: true, // Only pull data that needs syncing
      );

      if (!serverResponse.success) {
        debugPrint(
            '❌ Failed to fetch server schedules: ${serverResponse.error}');
        return ScheduleSyncResult(
          serverSchedules: [],
          syncedCount: 0,
          conflictsCount: 0,
          errorsCount: 1,
        );
      }

      final serverSchedules = serverResponse.data!;
      debugPrint(
          '📥 Retrieved ${serverSchedules.length} pending schedules from server');

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Process each server schedule
      for (final serverSchedule in serverSchedules) {
        try {
          // Get local schedule if exists
          final db = await _database.database;
          final localResult = await db.query(
            'schedules',
            where: 'id = ?',
            whereArgs: [serverSchedule.id],
          );

          if (localResult.isEmpty) {
            // New schedule from server - insert locally
            await _insertScheduleFromServer(serverSchedule);
            syncedCount++;
            debugPrint(
                '📥 Inserted new schedule from server: ${serverSchedule.title}');
          } else {
            final localSchedule = localResult.first;

            // Check if local schedule needs to be updated with server data
            if (await _scheduleNeedsUpdate(serverSchedule, localSchedule)) {
              await _updateLocalScheduleFromServer(
                  serverSchedule, localSchedule);
              syncedCount++;
              debugPrint(
                  '📥 Updated schedule from server: ${serverSchedule.title}');
            } else {
              // Check if server has pending status and needs sync completion
              if (await _hasServerSchedulePendingStatus(serverSchedule.id)) {
                await _markServerScheduleAsSynced(serverSchedule.id);
                debugPrint(
                    '🔄 Marked server schedule as synced: ${serverSchedule.title}');
              } else {
                debugPrint(
                    '⏭️ Schedule already up to date: ${serverSchedule.title}');
              }
            }
          }
        } catch (e) {
          errorsCount++;
          debugPrint(
              '❌ Error processing server schedule ${serverSchedule.id}: $e');
        }
      }

      debugPrint(
          '📥 Schedule pull completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');

      return ScheduleSyncResult(
        serverSchedules: serverSchedules,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Failed to pull server schedules: $e');
      return ScheduleSyncResult(
        serverSchedules: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  // Schedule helper methods (following document pattern)

  /// Mark schedule as synced after successful sync
  Future<void> _markScheduleAsSynced(
      String scheduleId, Schedule serverSchedule) async {
    final db = await _database.database;

    await db.update(
      'schedules',
      {
        'is_dirty': 0,
        'sync_status': 'synced',
        'last_synced_at': DateTime.now().toIso8601String(),
        'sync_version': 1, // Default sync version
      },
      where: 'id = ?',
      whereArgs: [scheduleId],
    );

    debugPrint('✅ Schedule marked as synced: $scheduleId');
  }

  /// Mark schedule with dependency error for later retry
  Future<void> _markScheduleWithDependencyError(
      String scheduleId, String error) async {
    try {
      final db = await _database.database;
      await db.update(
        'schedules',
        {
          'sync_status': 'error',
          'last_error': error,
          'retry_count': 0,
          'last_synced_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
      debugPrint(
          '❌ Schedule marked with dependency error: $scheduleId - $error');
    } catch (e) {
      debugPrint('❌ Failed to mark schedule dependency error: $e');
    }
  }

  /// Insert new schedule from server
  Future<void> _insertScheduleFromServer(Schedule serverSchedule) async {
    try {
      final db = await _database.database;

      final scheduleData = serverSchedule.toMap();
      scheduleData['is_dirty'] = 0;
      scheduleData['sync_status'] = 'synced';
      scheduleData['last_synced_at'] = DateTime.now().toIso8601String();

      await db.insert('schedules', scheduleData);
      debugPrint('📥 Inserted schedule from server: ${serverSchedule.title}');
    } catch (e) {
      debugPrint('❌ Failed to insert schedule from server: $e');
      rethrow;
    }
  }

  /// Check if local schedule needs to be updated with server data
  Future<bool> _scheduleNeedsUpdate(
      Schedule serverSchedule, Map<String, dynamic> localSchedule) async {
    final isDirty = (localSchedule['is_dirty'] as int) == 1;
    if (isDirty) return false; // Don't overwrite local changes

    final serverUpdated = serverSchedule.updatedAt;
    final localUpdated = DateTime.parse(localSchedule['updated_at'] as String);

    return serverUpdated.isAfter(localUpdated);
  }

  /// Update local schedule with server data
  Future<void> _updateLocalScheduleFromServer(
      Schedule serverSchedule, Map<String, dynamic> localSchedule) async {
    try {
      final db = await _database.database;

      final updateData = serverSchedule.toMap();
      updateData['is_dirty'] = 0;
      updateData['sync_status'] = 'synced';
      updateData['last_synced_at'] = DateTime.now().toIso8601String();

      await db.update(
        'schedules',
        updateData,
        where: 'id = ?',
        whereArgs: [serverSchedule.id],
      );

      debugPrint(
          '✅ Updated local schedule from server: ${serverSchedule.title}');
    } catch (e) {
      debugPrint('❌ Failed to update local schedule from server: $e');
      rethrow;
    }
  }

  /// Mark server schedule as synced (update server sync status)
  Future<void> _markServerScheduleAsSynced(String scheduleId) async {
    try {
      debugPrint(
          '📡 Updating server sync status to synced for schedule: $scheduleId');

      // Use the bulk sync API to mark this schedule as synced on the server
      final response = await _scheduleApiService.bulkSyncSchedules(
        scheduleIds: [scheduleId],
        operation: 'mark_synced',
      );

      if (response.success) {
        debugPrint('✅ Server schedule marked as synced: $scheduleId');
      } else {
        debugPrint(
            '❌ Failed to mark server schedule as synced: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ Error updating server sync status: $e');
      // Don't rethrow - local update succeeded, server sync status is less critical
    }
  }

  /// Check if server schedule has pending sync status
  /// Since we fetch only pending schedules (onlyPendingSync: true),
  /// any schedule that reaches this point has pending status on the server
  Future<bool> _hasServerSchedulePendingStatus(String scheduleId) async {
    // Since we only pull schedules with pending sync status,
    // any schedule that reaches this point has pending status
    debugPrint('🔍 Schedule $scheduleId was fetched with pending status');
    return true;
  }

  // =============================================================================
  // DEPENDENCY CHECKING METHODS
  // =============================================================================

  /// Ensure teacher exists on server and return the server teacher ID (unified ID system)
  Future<String?> _ensureTeacherExistsOnServer(String teacherId) async {
    try {
      debugPrint('🔍 Checking if teacher exists on server: $teacherId');

      // Get teacher from local database
      final db = await _database.database;
      final localTeacherResult = await db.query(
        'teachers',
        where: 'id = ?',
        whereArgs: [teacherId],
      );

      if (localTeacherResult.isEmpty) {
        debugPrint('❌ Teacher not found locally: $teacherId');
        return null;
      }

      final localTeacher = localTeacherResult.first;

      // Check if teacher is already synced
      final syncStatus = localTeacher['sync_status'] as String?;
      final isDirty = (localTeacher['is_dirty'] as int?) == 1;

      if (syncStatus == 'synced' && !isDirty) {
        // In unified ID system, return the teacher's ID (which should be the server ID)
        // But during transition period, we need to check if this is the correct server ID
        final username = localTeacher['username'] as String;

        // Check if there's a server teacher with this username
        final serverResponse =
            await _teacherApiService.getTeachers(search: username);
        if (serverResponse.success && serverResponse.data!.isNotEmpty) {
          final serverTeacher = serverResponse.data!.firstWhere(
            (teacher) => teacher.username == username,
            orElse: () => Teacher(
                id: '',
                username: '',
                fullName: '',
                university: '',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now()),
          );

          if (serverTeacher.id.isNotEmpty) {
            debugPrint(
                '✅ Teacher found on server: $teacherId (server_id: ${serverTeacher.id})');
            return serverTeacher.id; // Return the actual server ID
          }
        }

        // Teacher not found on server despite being marked as synced locally
        // This means we need to push the teacher to the server first
        debugPrint(
            '⚠️ Teacher marked as synced locally but not found on server. Pushing to server: $teacherId');

        // Get the local teacher and push to server
        final teacher = Teacher.fromMap(localTeacher);
        final syncResult =
            await _teacherApiService.pushTeacherToServer(teacher);

        if (syncResult.success) {
          final serverTeacher = syncResult.data!;
          await _updateLocalTeacherAfterSync(teacherId, serverTeacher);
          debugPrint(
              '✅ Teacher pushed to server successfully: $teacherId -> server ID: ${serverTeacher.id}');
          return serverTeacher.id; // Return the server teacher ID
        } else {
          debugPrint(
              '❌ Failed to push teacher to server: $teacherId - ${syncResult.error}');
          return null;
        }
      }

      // Teacher not synced yet - try to sync it first
      debugPrint('📤 Teacher not synced, attempting to sync first: $teacherId');
      final teacher = Teacher.fromMap(localTeacher);
      final syncResult = await _teacherApiService.pushTeacherToServer(teacher);

      if (syncResult.success) {
        final serverTeacher = syncResult.data!;
        await _updateLocalTeacherAfterSync(teacherId, serverTeacher);
        debugPrint(
            '✅ Teacher synced successfully: $teacherId -> server ID: ${serverTeacher.id}');
        return serverTeacher.id; // Return the server teacher ID
      } else {
        debugPrint(
            '❌ Failed to sync teacher: $teacherId - ${syncResult.error}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error checking teacher existence: $e');
      return null;
    }
  }

  /// Mark course with dependency error for later retry
  Future<void> _markCourseWithDependencyError(
      String courseId, String error) async {
    try {
      final db = await _database.database;
      await db.update(
        'courses',
        {
          'sync_status': SyncStatus.error.name,
          'conflict_data':
              '{"error": "$error", "type": "dependency_error"}', // Store error in conflict_data
          'last_synced_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [courseId],
      );
      debugPrint('🚨 Marked course with dependency error: $courseId - $error');
    } catch (e) {
      debugPrint('❌ Failed to mark course with dependency error: $e');
    }
  }

  /// Retry courses that failed due to dependency errors
  Future<void> retryCoursesWithDependencyErrors(String teacherId) async {
    try {
      debugPrint(
          '🔄 Retrying courses with dependency errors for teacher: $teacherId');

      final db = await _database.database;
      final coursesWithErrors = await db.query(
        'courses',
        where: 'teacher_id = ? AND sync_status = ? AND conflict_data LIKE ?',
        whereArgs: [teacherId, SyncStatus.error.name, '%dependency_error%'],
      );

      for (final courseMap in coursesWithErrors) {
        final courseId = courseMap['id'] as String;
        final courseName = courseMap['course_name'] as String;

        debugPrint('🔄 Retrying dependency-failed course: $courseName');

        // Reset status to pending and try again
        await db.update(
          'courses',
          {
            'sync_status': SyncStatus.pending.name,
            'is_dirty': 1,
            'conflict_data': null,
          },
          where: 'id = ?',
          whereArgs: [courseId],
        );
      }

      if (coursesWithErrors.isNotEmpty) {
        debugPrint('✅ Reset ${coursesWithErrors.length} courses for retry');
      }
    } catch (e) {
      debugPrint('❌ Error retrying dependency-failed courses: $e');
    }
  }

  // =============================================================================
  // UTILITY METHODS
  // =============================================================================

  /// Generate hash for conflict detection
  String _generateHash(Map<String, dynamic> data) {
    // Remove sync-specific fields and generate hash
    final cleanData = Map<String, dynamic>.from(data);
    cleanData.removeWhere((key, value) =>
        key.startsWith('sync_') ||
        key == 'is_dirty' ||
        key == 'conflict_data' ||
        key == 'last_synced_at');

    return cleanData.toString().hashCode.toString();
  }

  /// Emit sync event to listeners
  void _emitSyncEvent(SyncEvent event) {
    _syncEventController?.add(event);
    debugPrint('🔔 SyncEvent: ${event.type.name} - ${event.message}');
  }

  /// Get all active teachers from local database
  Future<List<Teacher>> _getActiveTeachers() async {
    try {
      final db = await _database.database;
      final maps = await db.query(
        'teachers',
        where: 'is_active = 1',
        orderBy: 'updated_at DESC',
      );

      final teachers = maps.map((map) => Teacher.fromMap(map)).toList();
      debugPrint(
          '👥 Found ${teachers.length} active teachers in local database');

      for (final teacher in teachers) {
        debugPrint(
            '   - ${teacher.fullName} (${teacher.username}) - ID: ${teacher.id}');
      }

      return teachers;
    } catch (e) {
      debugPrint('❌ Failed to get active teachers: $e');
      return [];
    }
  }

  // =============================================================================
  // TRANSACTION SYNC
  // =============================================================================

  /// Sync transactions for a specific teacher
  Future<TransactionSyncResult> syncTransactionsForTeacher(
      String teacherId) async {
    debugPrint(
        '💰 SyncManager: Starting transaction sync for teacher: $teacherId');

    try {
      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Step 1: Push local changes to server (dirty transactions)
      final pushResult = await _pushLocalTransactionsToServer(teacherId);
      syncedCount += pushResult.syncedCount;
      conflictsCount += pushResult.conflictsCount;
      errorsCount += pushResult.errorsCount;

      // Step 2: Pull server changes to local (pending transactions)
      final pullResult = await _pullServerTransactionsToLocal(teacherId);
      syncedCount += pullResult.syncedCount;
      conflictsCount += pullResult.conflictsCount;
      errorsCount += pullResult.errorsCount;

      debugPrint(
          '✅ SyncManager: Transaction sync completed - Synced: $syncedCount, Conflicts: $conflictsCount, Errors: $errorsCount');

      return TransactionSyncResult(
        serverTransactions: pullResult.serverTransactions,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ SyncManager: Transaction sync failed: $e');
      return TransactionSyncResult(
        serverTransactions: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Push local transaction changes to server
  Future<TransactionSyncResult> _pushLocalTransactionsToServer(
      String teacherId) async {
    debugPrint('📤 SyncManager: Pushing local transaction changes to server...');

    try {
      // Use TransactionSyncService to handle the sync
      final results =
          await _transactionSyncService.syncAllPendingTransactions();

      int syncedCount = 0;
      int errorsCount = 0;

      for (final result in results.values) {
        if (result.success) {
          syncedCount++;
        } else {
          errorsCount++;
        }
      }

      debugPrint(
          '📤 Pushed ${syncedCount} transactions, ${errorsCount} errors');

      return TransactionSyncResult(
        serverTransactions: [],
        syncedCount: syncedCount,
        conflictsCount: 0,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Failed to push local transactions: $e');
      return TransactionSyncResult(
        serverTransactions: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }

  /// Pull server transaction changes to local
  Future<TransactionSyncResult> _pullServerTransactionsToLocal(
      String teacherId) async {
    debugPrint('📥 SyncManager: Pulling server transaction changes to local...');

    try {
      // Fetch transactions from server
      final response = await _transactionApiService.getTransactionsByTeacher(
        teacherId,
        onlyPendingSync: false,
      );

      if (!response.success) {
        debugPrint('❌ Failed to fetch transactions from server');
        return TransactionSyncResult(
          serverTransactions: [],
          syncedCount: 0,
          conflictsCount: 0,
          errorsCount: 1,
        );
      }

      final serverTransactions = response.data ?? [];
      debugPrint(
          '📥 Received ${serverTransactions.length} transactions from server');

      int syncedCount = 0;
      int conflictsCount = 0;
      int errorsCount = 0;

      // Process each transaction - we already have the data, just save to local DB
      for (final serverTransaction in serverTransactions) {
        try {
          // Check if transaction exists locally
          final localTransaction = await _transactionSyncService
              .getTransactionById(serverTransaction.id);

          final db = await _database.database;

          if (localTransaction == null) {
            // New transaction from server - insert locally
            final transactionMap = serverTransaction.toMap();
            transactionMap['sync_status'] = 'synced';
            transactionMap['is_dirty'] = 0;
            transactionMap['last_synced_at'] = DateTime.now().toIso8601String();

            await db.insert('finance_transactions', transactionMap);
            debugPrint(
                '✅ Inserted new transaction from server: ${serverTransaction.id}');
            syncedCount++;
          } else {
            // Transaction exists - check if we should update
            final localMap = localTransaction.toMap();
            final serverMap = serverTransaction.toMap();

            // If local is dirty, we have a conflict
            if (localMap['is_dirty'] == 1) {
              debugPrint(
                  '⚠️ Conflict detected for transaction: ${serverTransaction.id}');
              conflictsCount++;
              // Keep local changes, don't overwrite
              continue;
            }

            // Update with server data
            serverMap['sync_status'] = 'synced';
            serverMap['is_dirty'] = 0;
            serverMap['last_synced_at'] = DateTime.now().toIso8601String();

            await db.update(
              'finance_transactions',
              serverMap,
              where: 'id = ?',
              whereArgs: [serverTransaction.id],
            );
            debugPrint(
                '✅ Updated transaction from server: ${serverTransaction.id}');
            syncedCount++;
          }
        } catch (e) {
          debugPrint(
              '❌ Error syncing transaction ${serverTransaction.id}: $e');
          errorsCount++;
        }
      }

      debugPrint(
          '📥 Pulled ${syncedCount} transactions, ${conflictsCount} conflicts, ${errorsCount} errors');

      return TransactionSyncResult(
        serverTransactions: serverTransactions,
        syncedCount: syncedCount,
        conflictsCount: conflictsCount,
        errorsCount: errorsCount,
      );
    } catch (e) {
      debugPrint('❌ Failed to pull server transactions: $e');
      return TransactionSyncResult(
        serverTransactions: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    }
  }
}

// =============================================================================
// SYNC RESULT CLASSES
// =============================================================================

/// Result of a transaction sync operation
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

/// Result of an assignment sync operation
class AssignmentSyncResult {
  final List<Assignment> serverAssignments;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  AssignmentSyncResult({
    required this.serverAssignments,
    required this.syncedCount,
    required this.conflictsCount,
    required this.errorsCount,
  });
}

// =============================================================================
// SYNC EVENTS
// =============================================================================

/// Sync event types for UI feedback
enum SyncEventType {
  started,
  progress,
  completed,
  error,
  conflict,
}

/// Sync event for UI to listen to
class SyncEvent {
  final SyncEventType type;
  final String message;
  final dynamic data;
  final DateTime timestamp;

  SyncEvent({
    required this.type,
    required this.message,
    this.data,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    return 'SyncEvent(type: $type, message: $message, timestamp: $timestamp)';
  }
}
