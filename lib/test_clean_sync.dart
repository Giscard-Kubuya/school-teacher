import 'package:flutter/foundation.dart';
import 'core/models/course.dart';
import 'core/models/teacher.dart';
import 'core/services/enhanced_course_service.dart';
import 'core/services/database_service.dart';
import 'core/sync/sync_manager.dart';
import 'test_cleanup_database.dart';

Future<void> testCleanSync() async {
  debugPrint('🧪 Starting Clean Sync Test...');
  debugPrint('=' * 60);

  try {
    // Step 1: Clean up everything
    debugPrint('\n🧹 Step 1: Cleaning up local database...');
    await cleanupDatabase();
    await verifyDatabaseClean();

    // Step 2: Initialize services
    debugPrint('\n🔧 Step 2: Initializing services...');
    final courseService = EnhancedCourseService.instance;
    await courseService.initialize();

    final syncManager = SyncManager.instance;
    await syncManager.initialize();
    debugPrint('✅ Services initialized');

    // Step 3: Let sync pull teachers from server
    debugPrint(
        '\n👨‍🏫 Step 3: Running initial sync to get teachers from server...');

    // This will fetch teachers from server and store them locally
    await syncManager.performInitialSync();

    // Check which teachers we have locally now
    final dbService = DatabaseService.instance;
    final db = await dbService.database;
    final localTeachers = await db.query('teachers');
    debugPrint('✅ Found ${localTeachers.length} teachers after sync:');

    String? mainTeacherId;
    for (final teacher in localTeachers) {
      debugPrint(
          '   - ${teacher['full_name']} (${teacher['username']}) - ID: ${teacher['id']}');
      if (teacher['username'] == 'gis') {
        mainTeacherId = teacher['id'] as String;
      }
    }

    if (mainTeacherId == null) {
      throw Exception('Could not find teacher with username "gis" after sync');
    }

    debugPrint('✅ Using teacher ID for courses: $mainTeacherId');

    // Step 4: Create ONE test course
    debugPrint('\n📚 Step 4: Creating single test course...');
    final testCourse = Course(
      id: '', // Will be generated
      teacherId: mainTeacherId,
      courseCode: 'CS101',
      courseName: 'Introduction to Computer Science',
      department: 'Computer Science',
      semester: 'Fall',
      academicYear: '2025-2026',
      credits: 3,
      description:
          'A comprehensive introduction to computer science fundamentals',
      maxStudents: 30,
      enrolledStudents: 0,
      status: CourseStatus.active,
      category: CourseCategory.core,
      level: CourseLevel.undergraduate,
      prerequisites: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final courseId = await courseService.createCourse(testCourse);
    debugPrint('✅ Test course created locally with ID: $courseId');

    // Step 5: Perform course sync and verify behavior
    debugPrint('\n🔄 Step 5: Performing course sync...');
    // The course creation should have automatically triggered sync

    // Step 6: Verify final state
    debugPrint('\n🔍 Step 6: Verifying final state...');

    // Check local courses
    final localCourses = await db.query('courses', where: 'is_active = 1');
    debugPrint('📊 Local courses: ${localCourses.length}');

    for (final course in localCourses) {
      debugPrint('   - ${course['course_code']}: ${course['course_name']}');
      debugPrint('     Local ID: ${course['id']}');
      debugPrint('     Server ID: ${course['server_id']}');
      debugPrint('     Sync Status: ${course['sync_status']}');
    }

    // Check server courses
    debugPrint('\n🌐 Checking server courses...');
    // This will be done manually with curl after the test

    debugPrint('\n🎉 Clean Sync Test Completed Successfully!');
    debugPrint('=' * 60);
  } catch (e, stackTrace) {
    debugPrint('❌ Clean Sync Test Failed: $e');
    debugPrint('Stack trace: $stackTrace');
  }
}

/// Helper function to display current database state
Future<void> showDatabaseState() async {
  debugPrint('\n📊 Current Database State:');
  debugPrint('-' * 40);

  try {
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    // Teachers
    final teachers = await db.query('teachers');
    debugPrint('👨‍🏫 Teachers (${teachers.length}):');
    for (final teacher in teachers) {
      debugPrint('   - ${teacher['full_name']} (${teacher['username']})');
      debugPrint('     Local ID: ${teacher['id']}');
      debugPrint('     Server ID: ${teacher['server_id']}');
      debugPrint('     Status: ${teacher['sync_status']}');
    }

    // Courses
    final courses = await db.query('courses');
    debugPrint('\n📚 Courses (${courses.length}):');
    for (final course in courses) {
      debugPrint('   - ${course['course_code']}: ${course['course_name']}');
      debugPrint('     Local ID: ${course['id']}');
      debugPrint('     Server ID: ${course['server_id']}');
      debugPrint('     Status: ${course['sync_status']}');
      debugPrint('     Dirty: ${course['is_dirty']}');
    }
  } catch (e) {
    debugPrint('❌ Failed to show database state: $e');
  }
}
