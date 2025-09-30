import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../models/student.dart';
import 'database_service.dart';

class StudentService {
  static final StudentService _instance = StudentService._internal();
  factory StudentService() => _instance;
  StudentService._internal();

  static StudentService get instance => _instance;

  final DatabaseService _db = DatabaseService.instance;

  // Tables are now managed by DatabaseService using centralized schema
  // No need to create tables here - they're created automatically

  // Student management methods
  Future<List<Student>> getStudentsByTeacher(String teacherId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1
      ORDER BY s.last_name, s.first_name
    ''', [teacherId]);

    return maps.map((map) => Student.fromMap(map)).toList();
  }

  Future<List<Student>> getStudentsByCourse(String courseId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.course_id = ? AND s.is_active = 1 AND e.status = 'active'
      ORDER BY s.last_name, s.first_name
    ''', [courseId]);

    return maps.map((map) => Student.fromMap(map)).toList();
  }

  Future<List<Student>> getStudentsByFaculty(
      String teacherId, String facultyId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.faculty_id = ? AND s.is_active = 1
      ORDER BY s.last_name, s.first_name
    ''', [teacherId, facultyId]);

    return maps.map((map) => Student.fromMap(map)).toList();
  }

  Future<List<Student>> getStudentsByDepartment(
      String teacherId, String departmentId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.department_id = ? AND s.is_active = 1
      ORDER BY s.last_name, s.first_name
    ''', [teacherId, departmentId]);

    return maps.map((map) => Student.fromMap(map)).toList();
  }

  Future<Student?> getStudentById(String studentId) async {
    final db = await _db.database;

    final maps = await db.query(
      'students',
      where: 'id = ?',
      whereArgs: [studentId],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Student.fromMap(maps.first);
  }

  Future<List<Student>> searchStudents(String teacherId, String query) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1 AND (
        s.first_name LIKE ? OR
        s.last_name LIKE ? OR
        s.student_id LIKE ? OR
        s.email LIKE ? OR
        s.department_name LIKE ? OR
        s.faculty_name LIKE ?
      )
      ORDER BY s.last_name, s.first_name
    ''', [
      teacherId,
      '%$query%',
      '%$query%',
      '%$query%',
      '%$query%',
      '%$query%',
      '%$query%'
    ]);

    return maps.map((map) => Student.fromMap(map)).toList();
  }

  // Course enrollment management
  Future<List<CourseEnrollment>> getStudentEnrollments(String studentId) async {
    final db = await _db.database;

    final maps = await db.query(
      'course_enrollments',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'enrolled_at DESC',
    );

    return maps.map((map) => CourseEnrollment.fromMap(map)).toList();
  }

  Future<List<CourseEnrollment>> getCourseEnrollments(String courseId) async {
    final db = await _db.database;

    final maps = await db.query(
      'course_enrollments',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'enrolled_at ASC',
    );

    return maps.map((map) => CourseEnrollment.fromMap(map)).toList();
  }

  Future<void> updateEnrollmentGrade(
      String enrollmentId, double grade, String? note) async {
    final db = await _db.database;

    await db.update(
      'course_enrollments',
      {
        'final_grade': grade,
        'grade_note': note,
        'completed_at': DateTime.now().toIso8601String(),
        'status': grade >= 60
            ? 'completed'
            : 'failed', // Assuming 60 is passing grade
      },
      where: 'id = ?',
      whereArgs: [enrollmentId],
    );
  }

  Future<void> updateAttendance(
      String enrollmentId, int attendanceCount, int totalSessions) async {
    final db = await _db.database;

    await db.update(
      'course_enrollments',
      {
        'attendance_count': attendanceCount,
        'total_sessions': totalSessions,
      },
      where: 'id = ?',
      whereArgs: [enrollmentId],
    );
  }

  // Faculty and Department management
  Future<List<Faculty>> getFaculties() async {
    final db = await _db.database;

    final maps = await db.query(
      'faculties',
      where: 'is_active = 1',
      orderBy: 'name ASC',
    );

    return maps.map((map) => Faculty.fromMap(map)).toList();
  }

  Future<List<Department>> getDepartmentsByFaculty(String facultyId) async {
    final db = await _db.database;

    final maps = await db.query(
      'departments',
      where: 'faculty_id = ? AND is_active = 1',
      whereArgs: [facultyId],
      orderBy: 'name ASC',
    );

    return maps.map((map) => Department.fromMap(map)).toList();
  }

  Future<List<Department>> getTeacherDepartments(String teacherId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT d.*
      FROM departments d
      INNER JOIN students s ON d.id = s.department_id
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND d.is_active = 1
      ORDER BY d.name ASC
    ''', [teacherId]);

    return maps.map((map) => Department.fromMap(map)).toList();
  }

  Future<List<Faculty>> getTeacherFaculties(String teacherId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT DISTINCT f.*
      FROM faculties f
      INNER JOIN students s ON f.id = s.faculty_id
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND f.is_active = 1
      ORDER BY f.name ASC
    ''', [teacherId]);

    return maps.map((map) => Faculty.fromMap(map)).toList();
  }

  // Analytics and statistics
  Future<Map<String, dynamic>> getStudentStats(String teacherId) async {
    final db = await _db.database;

    final totalStudentsResult = await db.rawQuery('''
      SELECT COUNT(DISTINCT s.id) as count
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1
    ''', [teacherId]);

    final activeEnrollmentsResult = await db.rawQuery('''
      SELECT COUNT(*) as count
      FROM course_enrollments e
      WHERE e.teacher_id = ? AND e.status = 'active'
    ''', [teacherId]);

    final completedEnrollmentsResult = await db.rawQuery('''
      SELECT COUNT(*) as count
      FROM course_enrollments e
      WHERE e.teacher_id = ? AND e.status = 'completed'
    ''', [teacherId]);

    final averageGradeResult = await db.rawQuery('''
      SELECT AVG(final_grade) as avg_grade
      FROM course_enrollments e
      WHERE e.teacher_id = ? AND e.final_grade IS NOT NULL
    ''', [teacherId]);

    final facultyCountResult = await db.rawQuery('''
      SELECT COUNT(DISTINCT s.faculty_id) as count
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1
    ''', [teacherId]);

    return {
      'totalStudents': totalStudentsResult.first['count'] ?? 0,
      'activeEnrollments': activeEnrollmentsResult.first['count'] ?? 0,
      'completedEnrollments': completedEnrollmentsResult.first['count'] ?? 0,
      'averageGrade': averageGradeResult.first['avg_grade'] ?? 0.0,
      'facultyCount': facultyCountResult.first['count'] ?? 0,
    };
  }

  Future<Map<String, int>> getStudentsByLevel(String teacherId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT s.level, COUNT(DISTINCT s.id) as count
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1
      GROUP BY s.level
      ORDER BY count DESC
    ''', [teacherId]);

    final result = <String, int>{};
    for (final map in maps) {
      final level = map['level'] as String? ?? 'unknown';
      final count = map['count'] as int? ?? 0;
      result[level] = count;
    }

    return result;
  }

  Future<Map<String, int>> getStudentsByDepartmentStats(
      String teacherId) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT s.department_name, COUNT(DISTINCT s.id) as count
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.teacher_id = ? AND s.is_active = 1
      GROUP BY s.department_name
      ORDER BY count DESC
    ''', [teacherId]);

    final result = <String, int>{};
    for (final map in maps) {
      final department = map['department_name'] as String? ?? 'Unknown';
      final count = map['count'] as int? ?? 0;
      result[department] = count;
    }

    return result;
  }

  // Filtering methods
  Future<List<Student>> getFilteredStudents({
    required String teacherId,
    String? facultyId,
    String? departmentId,
    String? courseId,
    AcademicLevel? level,
    AcademicStatus? status,
    int? yearOfStudy,
    String? searchQuery,
  }) async {
    final db = await _db.database;

    String whereClause = 'e.teacher_id = ? AND s.is_active = 1';
    List<dynamic> whereArgs = [teacherId];

    if (facultyId != null) {
      whereClause += ' AND s.faculty_id = ?';
      whereArgs.add(facultyId);
    }

    if (departmentId != null) {
      whereClause += ' AND s.department_id = ?';
      whereArgs.add(departmentId);
    }

    if (courseId != null) {
      whereClause += ' AND e.course_id = ?';
      whereArgs.add(courseId);
    }

    if (level != null) {
      whereClause += ' AND s.level = ?';
      whereArgs.add(level.name);
    }

    if (status != null) {
      whereClause += ' AND s.academic_status = ?';
      whereArgs.add(status.name);
    }

    if (yearOfStudy != null) {
      whereClause += ' AND s.year_of_study = ?';
      whereArgs.add(yearOfStudy);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause += ''' AND (
        s.first_name LIKE ? OR
        s.last_name LIKE ? OR
        s.student_id LIKE ? OR
        s.email LIKE ?
      )''';
      final queryParam = '%$searchQuery%';
      whereArgs.addAll([queryParam, queryParam, queryParam, queryParam]);
    }

    final maps = await db.rawQuery('''
      SELECT DISTINCT s.*
      FROM students s
      INNER JOIN course_enrollments e ON s.id = e.student_id
      WHERE $whereClause
      ORDER BY s.last_name, s.first_name
    ''', whereArgs);

    return maps.map((map) => Student.fromMap(map)).toList();
  }


  // Sample data creation - Tables are managed by DatabaseService
  Future<void> createSampleData() async {
    try {
      await _createSampleFaculties();
      await _createSampleDepartments();
      await _createSampleStudents();
      await _createSampleEnrollments();
    } catch (e) {
      debugPrint('Error creating sample data: $e');
      // Silently fail for now to avoid crashes
    }
  }

  // Force create sample data with proper error handling
  Future<bool> forceCreateSampleData() async {
    try {
      debugPrint('Starting force sample data creation...');

      // First ensure tables exist

      // Clear existing data
      final db = await _db.database;
      await db.delete('course_enrollments');
      await db.delete('students');
      await db.delete('departments');
      await db.delete('faculties');

      // Create fresh sample data
      await _createSampleFaculties();
      await _createSampleDepartments();
      await _createSampleStudents();
      await _createSampleEnrollments();

      // Debug: Check if data was actually inserted
      final facultyCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM faculties');
      final departmentCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM departments');
      final studentCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM students');
      final enrollmentCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM course_enrollments');

      debugPrint('Data insertion counts:');
      debugPrint('Faculties: ${facultyCount.first['count']}');
      debugPrint('Departments: ${departmentCount.first['count']}');
      debugPrint('Students: ${studentCount.first['count']}');
      debugPrint('Enrollments: ${enrollmentCount.first['count']}');

      debugPrint('Successfully created sample data');
      return true;
    } catch (e) {
      debugPrint('Error in forceCreateSampleData: $e');
      return false;
    }
  }

  Future<void> _createSampleFaculties() async {
    final db = await _db.database;

    final faculties = [
      Faculty(
        id: 'fac_1',
        name: 'Faculty of Engineering',
        description: 'Engineering and Technology programs',
        dean: 'Dr. Engineering Dean',
        createdAt: DateTime.now().subtract(const Duration(days: 365)),
        updatedAt: DateTime.now(),
      ),
      Faculty(
        id: 'fac_2',
        name: 'Faculty of Computer Science',
        description: 'Computer Science and Information Technology',
        dean: 'Dr. CS Dean',
        createdAt: DateTime.now().subtract(const Duration(days: 300)),
        updatedAt: DateTime.now(),
      ),
      Faculty(
        id: 'fac_3',
        name: 'Faculty of Business',
        description: 'Business and Management programs',
        dean: 'Dr. Business Dean',
        createdAt: DateTime.now().subtract(const Duration(days: 250)),
        updatedAt: DateTime.now(),
      ),
    ];

    for (final faculty in faculties) {
      await db.insert('faculties', faculty.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _createSampleDepartments() async {
    final db = await _db.database;

    final departments = [
      {
        'id': 'dept_1',
        'faculty_id': 'fac_2',
        'name': 'Computer Science',
        'description': 'Computer Science Department',
        'head': 'Dr. CS Head',
        'created_at': DateTime.now()
            .subtract(const Duration(days: 300))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
      {
        'id': 'dept_2',
        'faculty_id': 'fac_2',
        'name': 'Information Technology',
        'description': 'Information Technology Department',
        'head': 'Dr. IT Head',
        'created_at': DateTime.now()
            .subtract(const Duration(days: 280))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
      {
        'id': 'dept_3',
        'faculty_id': 'fac_1',
        'name': 'Software Engineering',
        'description': 'Software Engineering Department',
        'head': 'Dr. SE Head',
        'created_at': DateTime.now()
            .subtract(const Duration(days: 260))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
    ];

    for (final dept in departments) {
      await db.insert('departments', dept,
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _createSampleStudents() async {
    final db = await _db.database;

    final students = [
      {
        'id': 'std_1',
        'student_id': 'CS2022001', // Use student_id instead of student_number
        'first_name': 'Alice',
        'last_name': 'Johnson',
        'email': 'alice.johnson@university.edu',
        'phone': '+1-555-0101',
        'faculty_id': 'fac_2',
        'faculty_name': 'Faculty of Computer Science',
        'department_id': 'dept_1',
        'department_name': 'Computer Science',
        'program': 'Bachelor of Computer Science',
        'level': 'undergraduate',
        'year_of_study': 3,
        'gpa': 3.75,
        'academic_status': 'active',
        'date_of_birth': DateTime(2002, 5, 15).toIso8601String(),
        'gender': 'female',
        'nationality': 'American',
        'enrollment_date': DateTime(2022, 9, 1).toIso8601String(),
        'created_at': DateTime.now()
            .subtract(const Duration(days: 200))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
      {
        'id': 'std_2',
        'student_id': 'CS2021002',
        'first_name': 'Bob',
        'last_name': 'Smith',
        'email': 'bob.smith@university.edu',
        'phone': '+1-555-0102',
        'faculty_id': 'fac_2',
        'faculty_name': 'Faculty of Computer Science',
        'department_id': 'dept_1',
        'department_name': 'Computer Science',
        'program': 'Bachelor of Computer Science',
        'level': 'undergraduate',
        'year_of_study': 4,
        'gpa': 3.92,
        'academic_status': 'active',
        'date_of_birth': DateTime(2001, 8, 22).toIso8601String(),
        'gender': 'male',
        'nationality': 'Canadian',
        'enrollment_date': DateTime(2021, 9, 1).toIso8601String(),
        'created_at': DateTime.now()
            .subtract(const Duration(days: 180))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
      {
        'id': 'std_3',
        'student_id': 'IT2023003',
        'first_name': 'Carol',
        'last_name': 'Williams',
        'email': 'carol.williams@university.edu',
        'phone': '+1-555-0103',
        'faculty_id': 'fac_2',
        'faculty_name': 'Faculty of Computer Science',
        'department_id': 'dept_2',
        'department_name': 'Information Technology',
        'program': 'Bachelor of Information Technology',
        'level': 'undergraduate',
        'year_of_study': 2,
        'gpa': 3.55,
        'academic_status': 'active',
        'date_of_birth': DateTime(2003, 1, 10).toIso8601String(),
        'gender': 'female',
        'nationality': 'British',
        'enrollment_date': DateTime(2023, 9, 1).toIso8601String(),
        'created_at': DateTime.now()
            .subtract(const Duration(days: 150))
            .toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
      },
    ];

    for (final student in students) {
      await db.insert('students', student,
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _createSampleEnrollments() async {
    final db = await _db.database;

    final enrollments = [
      {
        'id': 'enr_1',
        'course_id': 'default_course_1',
        'course_name': 'Introduction to Programming',
        'course_code': 'CS101',
        'student_id': 'std_1',
        'teacher_id': 'default_teacher',
        'enrolled_at': DateTime.now()
            .subtract(const Duration(days: 30))
            .toIso8601String(), // Use enrolled_at instead of enrollment_date
        'status': 'active',
        'attendance_count': 25,
        'total_sessions': 30,
      },
      {
        'id': 'enr_2',
        'course_id': 'default_course_2',
        'course_name': 'Data Structures',
        'course_code': 'CS201',
        'student_id': 'std_2',
        'teacher_id': 'default_teacher',
        'enrolled_at':
            DateTime.now().subtract(const Duration(days: 45)).toIso8601String(),
        'status': 'active',
        'final_grade': 85.5,
        'attendance_count': 28,
        'total_sessions': 32,
      },
      {
        'id': 'enr_3',
        'course_id': 'default_course_1',
        'course_name': 'Introduction to Programming',
        'course_code': 'CS101',
        'student_id': 'std_3',
        'teacher_id': 'default_teacher',
        'enrolled_at':
            DateTime.now().subtract(const Duration(days: 20)).toIso8601String(),
        'status': 'active',
        'attendance_count': 18,
        'total_sessions': 22,
      },
      {
        'id': 'enr_4',
        'course_id': 'default_course_3',
        'course_name': 'Web Development',
        'course_code': 'CS301',
        'student_id': 'std_1',
        'teacher_id': 'default_teacher',
        'enrolled_at':
            DateTime.now().subtract(const Duration(days: 60)).toIso8601String(),
        'status': 'completed',
        'final_grade': 92.0,
        'completed_at':
            DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
        'attendance_count': 35,
        'total_sessions': 36,
      },
    ];

    for (final enrollment in enrollments) {
      // Add missing required fields
      final now = DateTime.now().toIso8601String();
      final completeEnrollment = {
        ...enrollment,
        'created_at': enrollment['created_at'] ?? now,
        'updated_at': enrollment['updated_at'] ?? now,
      };

      await db.insert('course_enrollments', completeEnrollment,
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // Debug methods to check database state
  Future<Map<String, dynamic>> debugDatabaseState() async {
    final db = await _db.database;

    try {
      // Count records in each table
      final studentsCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM students');
      final enrollmentsCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM course_enrollments');
      final facultiesCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM faculties');
      final departmentsCount =
          await db.rawQuery('SELECT COUNT(*) as count FROM departments');

      // Sample data from each table
      final sampleStudents = await db.query('students', limit: 3);
      final sampleEnrollments = await db.query('course_enrollments', limit: 3);

      return {
        'counts': {
          'students': studentsCount.first['count'],
          'enrollments': enrollmentsCount.first['count'],
          'faculties': facultiesCount.first['count'],
          'departments': departmentsCount.first['count'],
        },
        'sampleStudents': sampleStudents,
        'sampleEnrollments': sampleEnrollments,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  Future<List<Map<String, dynamic>>> debugGetStudentsByTeacherRaw(
      String teacherId) async {
    final db = await _db.database;

    try {
      final results = await db.rawQuery('''
        SELECT DISTINCT s.*
        FROM students s
        INNER JOIN course_enrollments e ON s.id = e.student_id
        WHERE e.teacher_id = ? AND s.is_active = 1
        ORDER BY s.last_name, s.first_name
      ''', [teacherId]);

      return results;
    } catch (e) {
      debugPrint('Error in debugGetStudentsByTeacherRaw: $e');
      return [];
    }
  }
}
