import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';

void main() async {
  // Initialize sqflite for desktop
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  try {
    // Get database path
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'school_teacher.db');

    print('Database path: $path');
    print('Database exists: ${await File(path).exists()}');

    if (!await File(path).exists()) {
      print('❌ Database file does not exist');
      return;
    }

    // Open database
    final db = await openDatabase(path);

    // Check what tables exist
    final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
    print('\n📋 Available tables:');
    for (final table in tables) {
      print('  - ${table['name']}');
    }

    // Check students table
    print('\n👥 Students table:');
    try {
      final studentCount = await db.rawQuery('SELECT COUNT(*) as count FROM students');
      print('  Total students: ${studentCount.first['count']}');

      if ((studentCount.first['count'] as int) > 0) {
        final students = await db.query('students', limit: 5);
        print('  Sample students:');
        for (final student in students) {
          print('    ${student['id']}: ${student['first_name']} ${student['last_name']} (${student['student_id']})');
        }
      }
    } catch (e) {
      print('  ❌ Error querying students: $e');
    }

    // Check course_enrollments table
    print('\n📚 Course enrollments table:');
    try {
      final enrollmentCount = await db.rawQuery('SELECT COUNT(*) as count FROM course_enrollments');
      print('  Total enrollments: ${enrollmentCount.first['count']}');

      if ((enrollmentCount.first['count'] as int) > 0) {
        final enrollments = await db.query('course_enrollments', limit: 5);
        print('  Sample enrollments:');
        for (final enrollment in enrollments) {
          print('    ${enrollment['id']}: Student ${enrollment['student_id']} -> Teacher ${enrollment['teacher_id']}');
        }
      }
    } catch (e) {
      print('  ❌ Error querying enrollments: $e');
    }

    // Check faculties table
    print('\n🏛️ Faculties table:');
    try {
      final facultyCount = await db.rawQuery('SELECT COUNT(*) as count FROM faculties');
      print('  Total faculties: ${facultyCount.first['count']}');
    } catch (e) {
      print('  ❌ Error querying faculties: $e');
    }

    // Test the actual query used by getStudentsByTeacher
    print('\n🔍 Testing getStudentsByTeacher query:');
    final testTeacherId = 'default_teacher';
    try {
      final results = await db.rawQuery('''
        SELECT DISTINCT s.*
        FROM students s
        INNER JOIN course_enrollments e ON s.id = e.student_id
        WHERE e.teacher_id = ? AND s.is_active = 1
        ORDER BY s.last_name, s.first_name
      ''', [testTeacherId]);

      print('  Query returned ${results.length} students for teacher "$testTeacherId"');
      for (final student in results) {
        print('    ${student['student_id']}: ${student['first_name']} ${student['last_name']}');
      }
    } catch (e) {
      print('  ❌ Error with getStudentsByTeacher query: $e');
    }

    await db.close();

  } catch (e) {
    print('❌ Error: $e');
  }
}