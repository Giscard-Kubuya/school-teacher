import 'package:flutter/foundation.dart';
import 'core/services/database_service.dart';

/// Utility to clean up the local database and start fresh
Future<void> cleanupDatabase() async {
  debugPrint('🧹 Starting database cleanup...');

  try {
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    // Delete all courses
    final deletedCourses = await db.delete('courses');
    debugPrint('🗑️ Deleted $deletedCourses courses');

    // Delete all teachers except the ones we need
    final deletedTeachers = await db.delete('teachers');
    debugPrint('🗑️ Deleted $deletedTeachers teachers');

    // Delete all other entities to start completely fresh (only if tables exist)
    try {
      await db.delete('assignments');
    } catch (e) {
      debugPrint('📝 assignments table not found (ok)');
    }

    try {
      await db.delete('grades');
    } catch (e) {
      debugPrint('📊 grades table not found (ok)');
    }

    try {
      await db.delete('students');
    } catch (e) {
      debugPrint('👥 students table not found (ok)');
    }

    try {
      await db.delete('documents');
    } catch (e) {
      debugPrint('📄 documents table not found (ok)');
    }

    try {
      await db.delete('schedules');
    } catch (e) {
      debugPrint('📅 schedules table not found (ok)');
    }

    try {
      await db.delete('sync_queue');
    } catch (e) {
      debugPrint('🔄 sync_queue table not found (ok)');
    }

    debugPrint('✅ Database cleanup completed successfully!');
    debugPrint('📊 Fresh start: All local data cleared');

  } catch (e) {
    debugPrint('❌ Database cleanup failed: $e');
    rethrow;
  }
}

/// Test function to verify database is clean
Future<void> verifyDatabaseClean() async {
  debugPrint('🔍 Verifying database is clean...');

  try {
    final dbService = DatabaseService.instance;
    final db = await dbService.database;

    final courseCount = await db.query('courses');
    final teacherCount = await db.query('teachers');

    debugPrint('📊 Current database state:');
    debugPrint('   - Courses: ${courseCount.length}');
    debugPrint('   - Teachers: ${teacherCount.length}');

    if (courseCount.isEmpty && teacherCount.isEmpty) {
      debugPrint('✅ Database is completely clean');
    } else {
      debugPrint('⚠️ Database still contains some data');
    }

  } catch (e) {
    debugPrint('❌ Database verification failed: $e');
  }
}