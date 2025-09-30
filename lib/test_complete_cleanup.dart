import 'package:flutter/foundation.dart';
import 'core/services/database_service.dart';

/// Complete cleanup of local database - remove everything
Future<void> completeLocalCleanup() async {
  debugPrint('🧹 Starting COMPLETE local database cleanup...');
  debugPrint('=' * 60);

  try {
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    // Count what we have before cleanup
    final beforeTeachers = await db.query('teachers');
    final beforeCourses = await db.query('courses');

    debugPrint('📊 Before cleanup:');
    debugPrint('   - Teachers: ${beforeTeachers.length}');
    debugPrint('   - Courses: ${beforeCourses.length}');

    // Delete all data
    debugPrint('\n🗑️ Deleting all data...');

    final deletedCourses = await db.delete('courses');
    debugPrint('   ✅ Deleted $deletedCourses courses');

    final deletedTeachers = await db.delete('teachers');
    debugPrint('   ✅ Deleted $deletedTeachers teachers');

    // Clean up other tables safely
    final tables = [
      'assignments', 'students', 'documents', 'schedules',
      'grades', 'messages', 'chats', 'finance_transactions'
    ];

    for (final table in tables) {
      try {
        final deleted = await db.delete(table);
        if (deleted > 0) {
          debugPrint('   ✅ Deleted $deleted records from $table');
        }
      } catch (e) {
        debugPrint('   ⚠️ Table $table not found (ok)');
      }
    }

    // Verify cleanup
    debugPrint('\n🔍 Verifying cleanup...');
    final afterTeachers = await db.query('teachers');
    final afterCourses = await db.query('courses');

    debugPrint('📊 After cleanup:');
    debugPrint('   - Teachers: ${afterTeachers.length}');
    debugPrint('   - Courses: ${afterCourses.length}');

    if (afterTeachers.isEmpty && afterCourses.isEmpty) {
      debugPrint('\n✅ SUCCESS: Local database is completely clean!');
    } else {
      debugPrint('\n❌ WARNING: Some data still remains');
    }

    debugPrint('=' * 60);

  } catch (e, stackTrace) {
    debugPrint('❌ Cleanup failed: $e');
    debugPrint('Stack trace: $stackTrace');
  }
}

/// Verify that local database is empty
Future<void> verifyLocalEmpty() async {
  debugPrint('\n🔍 Verifying local database is empty...');

  try {
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    final teachers = await db.query('teachers');
    final courses = await db.query('courses');

    debugPrint('📊 Current local state:');
    debugPrint('   - Teachers: ${teachers.length}');
    debugPrint('   - Courses: ${courses.length}');

    if (teachers.isEmpty && courses.isEmpty) {
      debugPrint('✅ Confirmed: Local database is empty');
      return;
    }

    debugPrint('📋 Remaining data:');
    if (teachers.isNotEmpty) {
      for (final teacher in teachers) {
        debugPrint('   👨‍🏫 Teacher: ${teacher['full_name']} (${teacher['id']})');
      }
    }

    if (courses.isNotEmpty) {
      for (final course in courses) {
        debugPrint('   📚 Course: ${course['course_name']} (${course['id']})');
      }
    }

  } catch (e) {
    debugPrint('❌ Verification failed: $e');
  }
}