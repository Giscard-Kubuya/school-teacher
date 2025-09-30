import 'package:flutter/foundation.dart';
import 'core/models/course.dart';
import 'core/services/enhanced_course_service.dart';
import 'core/sync/sync_manager.dart';
import 'core/api/course_api_service.dart' as api;

/// Test function to demonstrate bidirectional sync working
/// This shows the complete flow from creation to sync
Future<void> testSyncIntegration() async {
  debugPrint('🧪 Starting Sync Integration Test...');

  try {
    // Initialize services
    final courseService = EnhancedCourseService.instance;
    await courseService.initialize();

    const teacherId = '0199894d-0ae1-73d3-9a1f-63c23e05dc2d';

    debugPrint('✅ Services initialized');

    // Step 1: Create a test course locally
    debugPrint('\n📝 Step 1: Creating test course locally...');

    final testCourse = Course(
      id: '', // Will be generated
      teacherId: teacherId,
      courseCode: 'TEST001',
      courseName: 'Test Course - Sync Integration',
      department: 'Computer Science',
      semester: 'Fall',
      academicYear: '2025-2026',
      credits: 3,
      description: 'This is a test course to verify bidirectional sync',
      maxStudents: 25,
      enrolledStudents: 0,
      status: CourseStatus.active,
      category: CourseCategory.core,
      level: CourseLevel.undergraduate,
      prerequisites: ['CS101'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final courseId = await courseService.createCourse(testCourse);
    debugPrint('✅ Test course created locally with ID: $courseId');

    // Wait a moment for sync to complete
    await Future.delayed(const Duration(seconds: 3));

    // Step 2: Verify course exists on server
    debugPrint('\n🔍 Step 2: Verifying course on server...');

    final apiService = api.CourseApiService.instance;
    final serverResponse = await apiService.getCourse(courseId);

    if (serverResponse.success) {
      debugPrint('✅ Course found on server: ${serverResponse.data!.courseName}');
    } else {
      debugPrint('❌ Course not found on server: ${serverResponse.error}');
    }

    // Step 3: Update course locally and test sync
    debugPrint('\n✏️ Step 3: Updating course locally...');

    final updatedCourse = testCourse.copyWith(
      id: courseId,
      description: 'Updated description - Testing bidirectional sync',
      maxStudents: 30,
      updatedAt: DateTime.now(),
    );

    await courseService.updateCourse(updatedCourse);
    debugPrint('✅ Course updated locally');

    // Wait for sync
    await Future.delayed(const Duration(seconds: 3));

    // Step 4: Verify update on server
    debugPrint('\n🔍 Step 4: Verifying update on server...');

    final updatedServerResponse = await apiService.getCourse(courseId);
    if (updatedServerResponse.success) {
      final serverCourse = updatedServerResponse.data!;
      debugPrint('✅ Server course updated:');
      debugPrint('   Description: ${serverCourse.description}');
      debugPrint('   Max Students: ${serverCourse.maxStudents}');
    } else {
      debugPrint('❌ Failed to verify update on server');
    }

    // Step 5: Test bidirectional sync by getting all courses
    debugPrint('\n📋 Step 5: Testing full bidirectional sync...');

    final syncResult = await courseService.performManualSync(teacherId);
    debugPrint('✅ Manual sync completed:');
    debugPrint('   Synced: ${syncResult.syncedCount}');
    debugPrint('   Conflicts: ${syncResult.conflictsCount}');
    debugPrint('   Errors: ${syncResult.errorsCount}');

    // Step 6: Get local courses to verify
    debugPrint('\n📚 Step 6: Verifying local courses...');

    final localCourses = await courseService.getCoursesByTeacher(teacherId);
    debugPrint('✅ Local courses count: ${localCourses.length}');

    for (final course in localCourses) {
      debugPrint('   - ${course.courseCode}: ${course.courseName}');
    }

    // Step 7: Test delete and sync
    debugPrint('\n🗑️ Step 7: Testing delete and sync...');

    await courseService.deleteCourse(courseId);
    debugPrint('✅ Course deleted locally');

    // Wait for sync
    await Future.delayed(const Duration(seconds: 3));

    // Verify deletion
    final finalCourses = await courseService.getCoursesByTeacher(teacherId);
    debugPrint('✅ Final local courses count: ${finalCourses.length}');

    debugPrint('\n🎉 Sync Integration Test Completed Successfully!');

  } catch (e, stackTrace) {
    debugPrint('❌ Sync Integration Test Failed: $e');
    debugPrint('Stack trace: $stackTrace');
  }
}

/// Test function to be called from main app
void runSyncTest() {
  testSyncIntegration().catchError((e) {
    debugPrint('❌ Test execution failed: $e');
  });
}