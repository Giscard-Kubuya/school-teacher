import 'package:flutter/foundation.dart';
import 'core/models/course.dart';
import 'core/services/enhanced_course_service.dart';
import 'core/services/database_service.dart';
import 'test_cleanup_database.dart';

/// Simple test to create exactly ONE course and verify no duplicates
Future<void> testSingleCourse() async {
  debugPrint('🧪 Testing Single Course Creation (No Duplicates)');
  debugPrint('=' * 60);

  try {
    // Step 1: Clean everything
    debugPrint('\n🧹 Step 1: Cleaning up...');
    await cleanupDatabase();

    // Step 2: Initialize services
    debugPrint('\n🔧 Step 2: Initializing services...');
    final courseService = EnhancedCourseService.instance;
    await courseService.initialize();

    // Step 3: Check local state
    debugPrint('\n📊 Step 3: Checking initial state...');
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    final initialCourses = await db.query('courses');
    final initialTeachers = await db.query('teachers');
    debugPrint('📊 Initial state:');
    debugPrint('   - Local courses: ${initialCourses.length}');
    debugPrint('   - Local teachers: ${initialTeachers.length}');

    // Step 4: Create a test teacher locally (since server is clean)
    debugPrint('\n👨‍🏫 Step 4: Creating test teacher...');
    const testTeacherId = 'test_teacher_123';
    await db.insert('teachers', {
      'id': testTeacherId,
      'username': 'test_user',
      'full_name': 'Test Teacher',
      'university': 'Test University',
      'department': 'Computer Science',
      'email': 'test@example.com',
      'bio': null,
      'profile_image_path': null,
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
      'server_id': null, // Not synced yet
      'sync_status': 'pending',
      'last_synced_at': null,
      'sync_version': 1,
      'is_dirty': 1,
      'conflict_data': null,
      'sync_hash': null,
    });
    debugPrint('✅ Test teacher created locally');

    // Step 5: Create exactly ONE course
    debugPrint('\n📚 Step 5: Creating ONE course...');
    final testCourse = Course(
      id: '', // Will be generated
      teacherId: testTeacherId,
      courseCode: 'SIMPLE101',
      courseName: 'Simple Test Course',
      department: 'Computer Science',
      semester: 'Fall',
      academicYear: '2025-2026',
      credits: 3,
      description: 'A simple test course to verify clean sync behavior',
      maxStudents: 25,
      enrolledStudents: 0,
      status: CourseStatus.active,
      category: CourseCategory.core,
      level: CourseLevel.undergraduate,
      prerequisites: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // Create course WITHOUT triggering sync
    final courseMap = testCourse.toMap();
    courseMap['id'] = 'local_course_${DateTime.now().millisecondsSinceEpoch}';
    courseMap['server_id'] = null;
    courseMap['sync_status'] = 'pending';
    courseMap['is_dirty'] = 1;
    courseMap['last_synced_at'] = null;
    courseMap['sync_version'] = 1;
    courseMap['conflict_data'] = null;
    courseMap['sync_hash'] = null;

    await db.insert('courses', courseMap);
    debugPrint('✅ ONE course created locally: ${courseMap['id']}');

    // Step 6: Verify state
    debugPrint('\n🔍 Step 6: Verifying state...');
    final finalCourses = await db.query('courses');
    final finalTeachers = await db.query('teachers');

    debugPrint('📊 Final state:');
    debugPrint('   - Local courses: ${finalCourses.length}');
    debugPrint('   - Local teachers: ${finalTeachers.length}');

    if (finalCourses.length == 1) {
      debugPrint('✅ SUCCESS: Exactly 1 course created');
      final course = finalCourses.first;
      debugPrint('   - Course: ${course['course_name']}');
      debugPrint('   - ID: ${course['id']}');
      debugPrint('   - Teacher ID: ${course['teacher_id']}');
      debugPrint('   - Sync Status: ${course['sync_status']}');
    } else {
      debugPrint('❌ FAIL: Expected 1 course, got ${finalCourses.length}');
    }

    debugPrint('\n🎉 Single Course Test Completed!');
    debugPrint('=' * 60);

  } catch (e, stackTrace) {
    debugPrint('❌ Single Course Test Failed: $e');
    debugPrint('Stack trace: $stackTrace');
  }
}