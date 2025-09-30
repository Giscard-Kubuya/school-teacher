import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/course.dart';
import '../services/database_service.dart';
import '../sync/course_sync_service.dart';
import '../sync/sync_models.dart';

class CourseService {
  static final CourseService _instance = CourseService._internal();
  factory CourseService() => _instance;
  CourseService._internal();

  static CourseService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  CourseSyncService? _syncService;

  CourseSyncService get syncService {
    _syncService ??= CourseSyncService.instance;
    return _syncService!;
  }

  /// Create a new course
  Future<String> createCourse(Course course) async {
    debugPrint('📚 CourseService: Creating course ${course.courseCode}');

    final db = await _database.database;
    await db.insert('courses', course.toMap());

    debugPrint('✅ CourseService: Course created locally, initiating sync');
    return course.id;
  }

  /// Create a new course with sync support
  Future<String> createCourseWithSync(Course course) async {
    debugPrint(
        '🔄 CourseService: Creating course with sync - ${course.courseCode}');

    try {
      final courseId = await syncService.createCourseWithSync(course);
      debugPrint(
          '✅ CourseService: Course created with sync tracking - $courseId');
      return courseId;
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to create course with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get courses by teacher ID
  Future<List<Course>> getCoursesByTeacher(String teacherId) async {
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Course.fromMap(map)).toList();
  }

  /// Get course by ID
  Future<Course?> getCourseById(String courseId) async {
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [courseId],
    );
    return maps.isNotEmpty ? Course.fromMap(maps.first) : null;
  }

  /// Update course
  Future<void> updateCourse(Course course) async {
    debugPrint('📚 CourseService: Updating course ${course.id}');

    final db = await _database.database;
    await db.update(
      'courses',
      course.toMap(),
      where: 'id = ?',
      whereArgs: [course.id],
    );

    debugPrint('✅ CourseService: Course updated locally');
  }

  /// Update course with sync support
  Future<void> updateCourseWithSync(Course course) async {
    debugPrint('🔄 CourseService: Updating course with sync - ${course.id}');

    try {
      await syncService.updateCourseWithSync(course);
      debugPrint(
          '✅ CourseService: Course updated with sync tracking - ${course.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to update course with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete course
  Future<void> deleteCourse(String courseId) async {
    debugPrint('📚 CourseService: Deleting course $courseId');

    final db = await _database.database;
    await db.update(
      'courses',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [courseId],
    );

    debugPrint('✅ CourseService: Course deleted locally (soft delete)');
  }

  /// Delete course with sync support
  Future<void> deleteCourseWithSync(String courseId) async {
    debugPrint('🔄 CourseService: Deleting course with sync - $courseId');

    try {
      await syncService.deleteCourseWithSync(courseId);
      debugPrint(
          '✅ CourseService: Course deleted with sync tracking - $courseId');
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to delete course with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Search courses by teacher
  Future<List<Course>> searchCourses(String teacherId, String query) async {
    final allCourses = await getCoursesByTeacher(teacherId);

    if (query.isEmpty) return allCourses;

    return allCourses.where((course) {
      return course.courseName.toLowerCase().contains(query.toLowerCase()) ||
          course.courseCode.toLowerCase().contains(query.toLowerCase()) ||
          (course.description?.toLowerCase().contains(query.toLowerCase()) ??
              false);
    }).toList();
  }

  /// Get courses by status
  Future<List<Course>> getCoursesByStatus(
      String teacherId, dynamic status) async {
    String statusString = status.toString().split('.').last;
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'teacher_id = ? AND status = ? AND is_active = 1',
      whereArgs: [teacherId, statusString],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Course.fromMap(map)).toList();
  }

  /// Get courses by category
  Future<List<Course>> getCoursesByCategory(
      String teacherId, dynamic category) async {
    String categoryString = category.toString().split('.').last;
    final db = await _database.database;
    final maps = await db.query(
      'courses',
      where: 'teacher_id = ? AND category = ? AND is_active = 1',
      whereArgs: [teacherId, categoryString],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Course.fromMap(map)).toList();
  }

  /// Create sample data
  Future<void> createSampleData(String teacherId) async {
    debugPrint(
        '📚 CourseService: Creating sample courses for teacher $teacherId');

    try {
      // Check if we already have courses for this teacher
      final existingCourses = await getCoursesByTeacher(teacherId);
      if (existingCourses.isNotEmpty) {
        debugPrint(
            '📚 CourseService: Teacher already has ${existingCourses.length} courses, skipping sample data');
        return;
      }

      final now = DateTime.now();
      final currentYear = now.year;
      final semester = now.month < 6
          ? 'Spring'
          : now.month < 9
              ? 'Summer'
              : 'Fall';

      final sampleCourses = [
        Course(
          id: generateCourseId(),
          teacherId: teacherId,
          courseCode: 'CS101',
          courseName: 'Introduction to Computer Science',
          department: 'Computer Science',
          semester: semester,
          academicYear: '$currentYear-${currentYear + 1}',
          credits: 3,
          description:
              'A foundational course covering basic programming concepts, algorithms, and computer science fundamentals.',
          maxStudents: 30,
          enrolledStudents: 22,
          status: CourseStatus.active,
          category: CourseCategory.core,
          level: CourseLevel.undergraduate,
          prerequisites: [],
          createdAt: now,
          updatedAt: now,
        ),
        Course(
          id: generateCourseId(),
          teacherId: teacherId,
          courseCode: 'CS201',
          courseName: 'Data Structures and Algorithms',
          department: 'Computer Science',
          semester: semester,
          academicYear: '$currentYear-${currentYear + 1}',
          credits: 4,
          description:
              'Advanced study of data structures, algorithms, and their applications in problem solving.',
          maxStudents: 25,
          enrolledStudents: 18,
          status: CourseStatus.active,
          category: CourseCategory.core,
          level: CourseLevel.undergraduate,
          prerequisites: ['CS101'],
          createdAt: now,
          updatedAt: now,
        ),
        Course(
          id: generateCourseId(),
          teacherId: teacherId,
          courseCode: 'CS350',
          courseName: 'Web Development',
          department: 'Computer Science',
          semester: semester,
          academicYear: '$currentYear-${currentYear + 1}',
          credits: 3,
          description:
              'Modern web development techniques including HTML, CSS, JavaScript, and popular frameworks.',
          maxStudents: 20,
          enrolledStudents: 15,
          status: CourseStatus.active,
          category: CourseCategory.elective,
          level: CourseLevel.undergraduate,
          prerequisites: ['CS101'],
          createdAt: now,
          updatedAt: now,
        ),
      ];

      for (final course in sampleCourses) {
        await createCourse(course);
        debugPrint(
            '✅ CourseService: Created sample course: ${course.courseCode} - ${course.courseName}');
      }

      debugPrint(
          '🎉 CourseService: Successfully created ${sampleCourses.length} sample courses');
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to create sample data - $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  // =============================================================================
  // SYNC-RELATED METHODS
  // =============================================================================

  /// Get courses with sync status information
  Future<List<Map<String, dynamic>>> getCoursesWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 CourseService: Getting courses with sync status for teacher $teacherId');

    try {
      final results = await syncService.getCoursesWithSyncStatus(teacherId);
      debugPrint(
          '📊 CourseService: Found ${results.length} courses with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ CourseService: Failed to get courses with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending courses for a teacher
  Future<Map<String, SyncResult>> syncAllPendingCourses() async {
    debugPrint('🔄 CourseService: Starting bulk sync of all pending courses');

    try {
      final results = await syncService.syncAllPendingCourses();

      debugPrint(
          '📊 CourseService: Sync completed for ${results.length} courses');

      // Log detailed results
      int successful = 0, conflicts = 0, errors = 0;
      results.forEach((courseId, result) {
        if (result.success) {
          successful++;
          debugPrint('✅ CourseService: Sync success for $courseId');
        } else if (result.conflictData != null) {
          conflicts++;
          debugPrint('⚠️ CourseService: Conflict detected for $courseId');
        } else {
          errors++;
          debugPrint(
              '❌ CourseService: Sync error for $courseId - ${result.error}');
        }
      });

      debugPrint(
          '📋 CourseService: Sync summary - Success: $successful, Conflicts: $conflicts, Errors: $errors');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all courses for a teacher
  Future<Map<String, SyncResult>> forceSyncTeacherCourses(
      String teacherId) async {
    debugPrint(
        '🔄 CourseService: Force syncing all courses for teacher $teacherId');

    try {
      final results = await syncService.forceSyncTeacherCourses(teacherId);
      debugPrint(
          '✅ CourseService: Force sync completed for teacher $teacherId');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ CourseService: Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get sync statistics
  Future<Map<String, int>> getSyncStatistics() async {
    debugPrint('📊 CourseService: Getting sync statistics');

    try {
      final stats = await syncService.getSyncStats();
      debugPrint(
          '📊 CourseService: Sync stats - Total: ${stats['total']}, Pending: ${stats['pending']}, Synced: ${stats['synced']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get courses that have conflicts
  Future<List<Map<String, dynamic>>> getConflictedCourses() async {
    debugPrint('⚠️ CourseService: Getting courses with conflicts');

    try {
      final conflicted = await syncService.getConflictedEntities();
      debugPrint(
          '⚠️ CourseService: Found ${conflicted.length} courses with conflicts');

      // Log each conflicted course
      for (final course in conflicted) {
        debugPrint(
            '⚠️ CourseService: Conflict in course ${course['id']} - ${course['course_name']}');
      }

      return conflicted;
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to get conflicted courses - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific course to server
  Future<SyncResult> syncCourseToServer(String courseId) async {
    debugPrint('🚀 CourseService: Manually syncing course $courseId to server');

    try {
      final result = await syncService.syncCourseToServer(courseId);

      if (result.success) {
        debugPrint(
            '✅ CourseService: Manual sync to server successful for $courseId');
      } else if (result.conflictData != null) {
        debugPrint(
            '⚠️ CourseService: Manual sync to server detected conflict for $courseId');
      } else {
        debugPrint(
            '❌ CourseService: Manual sync to server failed for $courseId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ CourseService: Failed manual sync to server for $courseId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific course from server
  Future<SyncResult> syncCourseFromServer(String courseId,
      {String? serverId}) async {
    debugPrint(
        '📥 CourseService: Manually syncing course $courseId from server');

    try {
      final result =
          await syncService.syncCourseFromServer(courseId, serverId: serverId);

      if (result.success) {
        debugPrint(
            '✅ CourseService: Manual sync from server successful for $courseId');
      } else if (result.conflictData != null) {
        debugPrint(
            '⚠️ CourseService: Manual sync from server detected conflict for $courseId');
      } else {
        debugPrint(
            '❌ CourseService: Manual sync from server failed for $courseId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ CourseService: Failed manual sync from server for $courseId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Initialize sync system (call this on app startup)
  Future<void> initializeSync() async {
    debugPrint('🚀 CourseService: Initializing sync system');

    try {
      // Get initial sync statistics
      final stats = await getSyncStatistics();
      debugPrint(
          '📊 CourseService: Initial sync state - Pending: ${stats['pending']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');

      // If there are pending items, log them
      if ((stats['pending'] ?? 0) > 0) {
        debugPrint(
            '⏳ CourseService: Found ${stats['pending']} courses pending sync');
      }

      // If there are conflicts, log them
      if ((stats['conflicts'] ?? 0) > 0) {
        debugPrint(
            '⚠️ CourseService: Found ${stats['conflicts']} courses with conflicts requiring attention');
      }

      debugPrint('✅ CourseService: Sync system initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ CourseService: Failed to initialize sync system - $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - sync initialization failure shouldn't crash the app
    }
  }

  /// Generate unique course ID
  String generateCourseId() {
    return 'course_${DateTime.now().millisecondsSinceEpoch}';
  }
}
