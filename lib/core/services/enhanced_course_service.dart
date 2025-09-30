import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/course.dart';
import '../services/database_service.dart';
import '../api/course_api_service.dart' as api;
import '../sync/sync_manager.dart';
import '../sync/sync_models.dart';

/// Enhanced CourseService with full API integration and bidirectional sync
/// This replaces the old CourseService with modern API-first approach
///
/// Key Features:
/// - Offline-first: Always works locally, syncs when connected
/// - Bidirectional sync: Auto-sync between local and server
/// - Conflict resolution: Handles sync conflicts gracefully
/// - Real-time updates: Listens to sync events for UI updates
class EnhancedCourseService {
  static final EnhancedCourseService _instance = EnhancedCourseService._internal();
  factory EnhancedCourseService() => _instance;
  EnhancedCourseService._internal();

  static EnhancedCourseService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final api.CourseApiService _apiService = api.CourseApiService.instance;
  final SyncManager _syncManager = SyncManager.instance;

  StreamController<List<Course>>? _coursesController;
  StreamController<CourseServiceEvent>? _eventsController;

  /// Stream of course updates for UI to listen to
  Stream<List<Course>> get coursesStream {
    _coursesController ??= StreamController<List<Course>>.broadcast();
    return _coursesController!.stream;
  }

  /// Stream of service events for UI feedback
  Stream<CourseServiceEvent> get eventsStream {
    _eventsController ??= StreamController<CourseServiceEvent>.broadcast();
    return _eventsController!.stream;
  }

  // =============================================================================
  // INITIALIZATION
  // =============================================================================

  /// Initialize the enhanced course service
  Future<void> initialize() async {
    debugPrint('🚀 EnhancedCourseService: Initializing...');

    // Initialize sync manager
    await _syncManager.initialize();

    // Listen to sync events
    _syncManager.syncEvents.listen(_handleSyncEvent);

    debugPrint('✅ EnhancedCourseService: Initialized successfully');
  }

  /// Dispose the service
  void dispose() {
    _coursesController?.close();
    _eventsController?.close();
    _coursesController = null;
    _eventsController = null;
    _syncManager.dispose();
    debugPrint('🗑️ EnhancedCourseService: Disposed');
  }

  // =============================================================================
  // COURSE CRUD OPERATIONS
  // =============================================================================

  /// Create a new course (offline-first with auto-sync)
  Future<String> createCourse(Course course) async {
    debugPrint('➕ EnhancedCourseService: Creating course ${course.courseCode}');

    _emitEvent(CourseServiceEvent(
      type: CourseServiceEventType.creating,
      message: 'Creating course ${course.courseName}...',
    ));

    try {
      // Step 1: Create locally first (offline-first)
      final courseId = await _createCourseLocally(course);

      // Step 2: Trigger immediate sync if connected
      _triggerImmediateSync(course.teacherId);

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.created,
        message: 'Course ${course.courseName} created successfully',
        data: courseId,
      ));

      // Step 3: Refresh courses list
      await _refreshCoursesForTeacher(course.teacherId);

      debugPrint('✅ EnhancedCourseService: Course created with ID: $courseId');
      return courseId;

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to create course: $e');

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.error,
        message: 'Failed to create course: $e',
      ));

      rethrow;
    }
  }

  /// Get courses by teacher (with live updates)
  Future<List<Course>> getCoursesByTeacher(String teacherId) async {
    debugPrint('📋 EnhancedCourseService: Getting courses for teacher $teacherId');

    try {
      // Get from local database
      final courses = await _getLocalCoursesByTeacher(teacherId);

      // Emit to stream for real-time updates
      _coursesController?.add(courses);

      debugPrint('📋 Found ${courses.length} courses for teacher $teacherId');
      return courses;

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to get courses: $e');
      rethrow;
    }
  }

  /// Get specific course by ID
  Future<Course?> getCourseById(String courseId) async {
    debugPrint('🔍 EnhancedCourseService: Getting course by ID: $courseId');

    try {
      final db = await _database.database;
      final maps = await db.query(
        'courses',
        where: 'id = ? AND is_active = 1',
        whereArgs: [courseId],
      );

      if (maps.isNotEmpty) {
        final course = Course.fromMap(maps.first);
        debugPrint('✅ Found course: ${course.courseName}');
        return course;
      }

      debugPrint('❌ Course not found: $courseId');
      return null;

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to get course: $e');
      rethrow;
    }
  }

  /// Update course (offline-first with auto-sync)
  Future<void> updateCourse(Course course) async {
    debugPrint('✏️ EnhancedCourseService: Updating course ${course.courseCode}');

    _emitEvent(CourseServiceEvent(
      type: CourseServiceEventType.updating,
      message: 'Updating course ${course.courseName}...',
    ));

    try {
      // Step 1: Update locally first
      await _updateCourseLocally(course);

      // Step 2: Trigger immediate sync if connected
      _triggerImmediateSync(course.teacherId);

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.updated,
        message: 'Course ${course.courseName} updated successfully',
      ));

      // Step 3: Refresh courses list
      await _refreshCoursesForTeacher(course.teacherId);

      debugPrint('✅ EnhancedCourseService: Course updated successfully');

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to update course: $e');

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.error,
        message: 'Failed to update course: $e',
      ));

      rethrow;
    }
  }

  /// Delete course (soft delete with auto-sync)
  Future<void> deleteCourse(String courseId) async {
    debugPrint('🗑️ EnhancedCourseService: Deleting course $courseId');

    try {
      // Get course details for event
      final course = await getCourseById(courseId);
      final courseName = course?.courseName ?? 'Unknown';
      final teacherId = course?.teacherId;

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.deleting,
        message: 'Deleting course $courseName...',
      ));

      // Step 1: Soft delete locally
      await _deleteCourseLocally(courseId);

      // Step 2: Trigger immediate sync if connected
      if (teacherId != null) {
        _triggerImmediateSync(teacherId);
      }

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.deleted,
        message: 'Course $courseName deleted successfully',
      ));

      // Step 3: Refresh courses list
      if (teacherId != null) {
        await _refreshCoursesForTeacher(teacherId);
      }

      debugPrint('✅ EnhancedCourseService: Course deleted successfully');

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to delete course: $e');

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.error,
        message: 'Failed to delete course: $e',
      ));

      rethrow;
    }
  }

  // =============================================================================
  // SYNC OPERATIONS
  // =============================================================================

  /// Perform manual sync for a teacher
  Future<api.SyncResult> performManualSync(String teacherId) async {
    debugPrint('🔄 EnhancedCourseService: Manual sync requested for teacher $teacherId');

    _emitEvent(CourseServiceEvent(
      type: CourseServiceEventType.syncing,
      message: 'Syncing courses with server...',
    ));

    try {
      final result = await _syncManager.performManualSync(teacherId);

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.syncCompleted,
        message: 'Sync completed: ${result.syncedCount} courses synced',
        data: result,
      ));

      // Refresh local courses list
      await _refreshCoursesForTeacher(teacherId);

      return result;

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Manual sync failed: $e');

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.error,
        message: 'Sync failed: $e',
      ));

      rethrow;
    }
  }

  /// Get sync status for courses
  Future<api.CourseSyncStatus> getSyncStatus({String? teacherId}) async {
    debugPrint('📊 EnhancedCourseService: Getting sync status');

    try {
      final response = await _apiService.getSyncStatus(teacherId: teacherId);
      if (response.success) {
        return response.data!;
      } else {
        throw Exception(response.error ?? 'Failed to get sync status');
      }
    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to get sync status: $e');
      rethrow;
    }
  }

  /// Get courses with conflicts
  Future<List<api.CourseConflict>> getSyncConflicts() async {
    debugPrint('⚠️ EnhancedCourseService: Getting sync conflicts');

    try {
      final response = await _apiService.getSyncConflicts();
      if (response.success) {
        return response.data!;
      } else {
        throw Exception(response.error ?? 'Failed to get conflicts');
      }
    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to get conflicts: $e');
      rethrow;
    }
  }

  /// Resolve a sync conflict
  Future<void> resolveConflict(
    String courseId,
    api.ConflictResolution resolution, {
    Course? mergedCourse,
  }) async {
    debugPrint('🔧 EnhancedCourseService: Resolving conflict for course $courseId');

    try {
      final response = await _apiService.resolveConflict(
        courseId,
        resolution,
        mergedCourse: mergedCourse,
      );

      if (!response.success) {
        throw Exception(response.error ?? 'Failed to resolve conflict');
      }

      _emitEvent(CourseServiceEvent(
        type: CourseServiceEventType.conflictResolved,
        message: 'Conflict resolved for course $courseId',
      ));

      debugPrint('✅ EnhancedCourseService: Conflict resolved successfully');

    } catch (e) {
      debugPrint('❌ EnhancedCourseService: Failed to resolve conflict: $e');
      rethrow;
    }
  }

  // =============================================================================
  // PRIVATE HELPER METHODS
  // =============================================================================

  /// Create course locally with sync metadata
  Future<String> _createCourseLocally(Course course) async {
    final db = await _database.database;
    final now = DateTime.now();

    final courseWithSync = course.copyWith(
      id: course.id.isEmpty ? generateCourseId() : course.id,
      createdAt: now,
      updatedAt: now,
    );

    final courseData = courseWithSync.toMap();
    courseData.addAll({
      'is_dirty': 1,
      'sync_status': SyncStatus.pending.name,
      'sync_version': 1,
      'last_synced_at': now.toIso8601String(),
    });

    await db.insert('courses', courseData);
    debugPrint('💾 Course created locally: ${courseWithSync.id}');

    return courseWithSync.id;
  }

  /// Update course locally with sync metadata
  Future<void> _updateCourseLocally(Course course) async {
    final db = await _database.database;
    final now = DateTime.now();

    final updatedCourse = course.copyWith(updatedAt: now);
    final courseData = updatedCourse.toMap();
    courseData.addAll({
      'is_dirty': 1,
      'sync_status': SyncStatus.pending.name,
      'sync_version': (courseData['sync_version'] as int? ?? 1) + 1,
      'last_synced_at': now.toIso8601String(),
    });

    await db.update(
      'courses',
      courseData,
      where: 'id = ?',
      whereArgs: [course.id],
    );

    debugPrint('💾 Course updated locally: ${course.id}');
  }

  /// Delete course locally (soft delete)
  Future<void> _deleteCourseLocally(String courseId) async {
    final db = await _database.database;
    final now = DateTime.now();

    await db.update(
      'courses',
      {
        'is_active': 0,
        'is_dirty': 1,
        'sync_status': SyncStatus.pending.name,
        'updated_at': now.toIso8601String(),
        'last_synced_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [courseId],
    );

    debugPrint('💾 Course soft deleted locally: $courseId');
  }

  /// Get local courses by teacher
  Future<List<Course>> _getLocalCoursesByTeacher(String teacherId) async {
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
      orderBy: 'updated_at DESC',
    );

    return maps.map((map) => Course.fromMap(map)).toList();
  }

  /// Refresh courses for a teacher and emit to stream
  Future<void> _refreshCoursesForTeacher(String teacherId) async {
    try {
      final courses = await _getLocalCoursesByTeacher(teacherId);
      _coursesController?.add(courses);
      debugPrint('🔄 Refreshed courses list: ${courses.length} courses');
    } catch (e) {
      debugPrint('❌ Failed to refresh courses list: $e');
    }
  }

  /// Trigger immediate sync (fire and forget)
  void _triggerImmediateSync(String teacherId) {
    // Fire and forget - don't wait for sync to complete
    _syncManager.performBidirectionalSyncForTeacher(teacherId).catchError((e) {
      debugPrint('❌ Background sync failed: $e');
      return api.SyncResult(
        serverCourses: [],
        syncedCount: 0,
        conflictsCount: 0,
        errorsCount: 1,
      );
    });
  }

  /// Handle sync events from SyncManager
  void _handleSyncEvent(SyncEvent syncEvent) {
    debugPrint('🔔 Sync event received: ${syncEvent.type.name} - ${syncEvent.message}');

    // Convert sync events to course service events
    CourseServiceEventType eventType;
    switch (syncEvent.type) {
      case SyncEventType.started:
        eventType = CourseServiceEventType.syncing;
        break;
      case SyncEventType.completed:
        eventType = CourseServiceEventType.syncCompleted;
        break;
      case SyncEventType.error:
        eventType = CourseServiceEventType.error;
        break;
      case SyncEventType.conflict:
        eventType = CourseServiceEventType.conflictDetected;
        break;
      default:
        eventType = CourseServiceEventType.syncing;
    }

    _emitEvent(CourseServiceEvent(
      type: eventType,
      message: syncEvent.message,
      data: syncEvent.data,
    ));
  }

  /// Emit service event
  void _emitEvent(CourseServiceEvent event) {
    _eventsController?.add(event);
    debugPrint('📢 CourseService event: ${event.type.name} - ${event.message}');
  }

  /// Generate unique course ID
  String generateCourseId() {
    return 'course_${DateTime.now().millisecondsSinceEpoch}';
  }
}

// =============================================================================
// COURSE SERVICE EVENTS
// =============================================================================

/// Course service event types
enum CourseServiceEventType {
  creating,
  created,
  updating,
  updated,
  deleting,
  deleted,
  syncing,
  syncCompleted,
  conflictDetected,
  conflictResolved,
  error,
}

/// Course service event for UI feedback
class CourseServiceEvent {
  final CourseServiceEventType type;
  final String message;
  final dynamic data;
  final DateTime timestamp;

  CourseServiceEvent({
    required this.type,
    required this.message,
    this.data,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    return 'CourseServiceEvent(type: $type, message: $message, timestamp: $timestamp)';
  }
}