/// Test file to demonstrate course sync functionality
/// This file can be deleted after testing
import 'package:flutter/foundation.dart';
import 'core/models/course.dart';
import 'core/services/course_service.dart';

/// Test the sync functionality
Future<void> testSyncFunctionality() async {
  debugPrint('🧪 === STARTING SYNC FUNCTIONALITY TEST ===');

  try {
    final courseService = CourseService.instance;
    final teacherId = 'teacher_test_${DateTime.now().millisecondsSinceEpoch}';

    // Initialize sync system
    debugPrint('🚀 Initializing sync system...');
    await courseService.initializeSync();

    // Create a test course with sync
    debugPrint('📚 Creating test course with sync...');
    final testCourse = Course(
      id: courseService.generateCourseId(),
      teacherId: teacherId,
      courseCode: 'CS101',
      courseName: 'Introduction to Computer Science',
      department: 'Computer Science',
      semester: 'Fall 2024',
      academicYear: '2024-2025',
      credits: 3,
      description: 'A foundational course in computer science principles.',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final courseId = await courseService.createCourseWithSync(testCourse);
    debugPrint('✅ Test course created with ID: $courseId');

    // Get sync statistics
    debugPrint('📊 Getting sync statistics...');
    final stats = await courseService.getSyncStatistics();
    debugPrint('📊 Current sync stats: $stats');

    // Test updating course with sync
    debugPrint('✏️ Testing course update with sync...');
    final updatedCourse = testCourse.copyWith(
      courseName: 'Advanced Computer Science',
      description: 'An updated course description.',
      updatedAt: DateTime.now(),
    );

    await courseService.updateCourseWithSync(updatedCourse);
    debugPrint('✅ Course updated with sync');

    // Test manual sync to server
    debugPrint('🚀 Testing manual sync to server...');
    final syncResult = await courseService.syncCourseToServer(courseId);

    if (syncResult.success) {
      debugPrint('✅ Manual sync to server successful');
    } else if (syncResult.conflictData != null) {
      debugPrint('⚠️ Sync conflict detected - this is expected in testing');
    } else {
      debugPrint('❌ Sync failed: ${syncResult.error}');
    }

    // Get updated sync statistics
    debugPrint('📊 Getting updated sync statistics...');
    final newStats = await courseService.getSyncStatistics();
    debugPrint('📊 Updated sync stats: $newStats');

    // Test bulk sync
    debugPrint('🔄 Testing bulk sync...');
    final bulkResults = await courseService.syncAllPendingCourses();
    debugPrint('📊 Bulk sync completed for ${bulkResults.length} courses');

    // Test conflict detection (create a conflict scenario)
    debugPrint('⚠️ Testing conflict detection...');
    final conflictTestCourse = Course(
      id: 'course_conflict_test',
      teacherId: teacherId,
      courseCode: 'CS999',
      courseName: 'Conflict Test Course',
      department: 'Test Department',
      semester: 'Test Semester',
      academicYear: '2024-2025',
      credits: 1,
      description: 'Course designed to test conflict resolution.',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final conflictCourseId = await courseService.createCourseWithSync(conflictTestCourse);
    debugPrint('✅ Conflict test course created: $conflictCourseId');

    // Try to sync conflict course (this should trigger simulated conflict)
    final conflictResult = await courseService.syncCourseToServer(conflictCourseId);

    if (conflictResult.conflictData != null) {
      debugPrint('✅ Conflict detection working - found simulated conflict');
    }

    // Get courses with conflicts
    final conflictedCourses = await courseService.getConflictedCourses();
    debugPrint('⚠️ Found ${conflictedCourses.length} courses with conflicts');

    // Clean up - delete test courses
    debugPrint('🧹 Cleaning up test data...');
    await courseService.deleteCourseWithSync(courseId);
    await courseService.deleteCourseWithSync(conflictCourseId);

    debugPrint('✅ === SYNC FUNCTIONALITY TEST COMPLETED SUCCESSFULLY ===');

  } catch (e, stackTrace) {
    debugPrint('❌ === SYNC FUNCTIONALITY TEST FAILED ===');
    debugPrint('Error: $e');
    debugPrint('Stack trace: $stackTrace');
    rethrow;
  }
}

/// Entry point for testing
void main() async {
  debugPrint('🧪 Starting sync functionality test...');
  await testSyncFunctionality();
  debugPrint('🧪 Test completed.');
}