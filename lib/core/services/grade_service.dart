import 'dart:async';
import 'dart:math';
import 'database_service.dart';

import '../models/grade.dart';

class GradeService {
  static final GradeService _instance = GradeService._internal();
  factory GradeService() => _instance;
  GradeService._internal();

  static GradeService get instance => _instance;

  final DatabaseService _databaseService = DatabaseService.instance;

  // Create and Update Operations
  Future<bool> createGrade(Grade grade) async {
    try {
      final db = await _databaseService.database;
      await db.insert('grades', grade.toMap());
      return true;
    } catch (e) {
      print('Error creating grade: $e');
      return false;
    }
  }

  Future<bool> updateGrade(Grade grade) async {
    try {
      final db = await _databaseService.database;
      final updatedGrade = grade.copyWith(updatedAt: DateTime.now());
      await db.update(
        'grades',
        updatedGrade.toMap(),
        where: 'id = ?',
        whereArgs: [grade.id],
      );
      return true;
    } catch (e) {
      print('Error updating grade: $e');
      return false;
    }
  }

  Future<bool> deleteGrade(String gradeId) async {
    try {
      final db = await _databaseService.database;
      await db.delete('grades', where: 'id = ?', whereArgs: [gradeId]);
      return true;
    } catch (e) {
      print('Error deleting grade: $e');
      return false;
    }
  }

  // Read Operations
  Future<List<Grade>> getGradesByTeacher(String teacherId) async {
    try {
      // TODO: Grades table doesn't exist in current schema
      // Return empty list for now
      return [];
    } catch (e) {
      print('Error getting grades by teacher: $e');
      return [];
    }
  }

  Future<List<Grade>> getGradesByCourse(String courseId) async {
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'grades',
        where: 'courseId = ?',
        whereArgs: [courseId],
        orderBy: 'updatedAt DESC',
      );
      return maps.map((map) => Grade.fromMap(map)).toList();
    } catch (e) {
      print('Error getting grades by course: $e');
      return [];
    }
  }

  Future<List<Grade>> getGradesByStudent(String studentId) async {
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'grades',
        where: 'studentId = ?',
        whereArgs: [studentId],
        orderBy: 'updatedAt DESC',
      );
      return maps.map((map) => Grade.fromMap(map)).toList();
    } catch (e) {
      print('Error getting grades by student: $e');
      return [];
    }
  }

  Future<List<Grade>> getGradesByAssignment(String assignmentId) async {
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'grades',
        where: 'assignmentId = ?',
        whereArgs: [assignmentId],
        orderBy: 'updatedAt DESC',
      );
      return maps.map((map) => Grade.fromMap(map)).toList();
    } catch (e) {
      print('Error getting grades by assignment: $e');
      return [];
    }
  }

  Future<Grade?> getGrade(String gradeId) async {
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'grades',
        where: 'id = ?',
        whereArgs: [gradeId],
      );
      if (maps.isNotEmpty) {
        return Grade.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      print('Error getting grade: $e');
      return null;
    }
  }

  // Advanced Filtering and Searching
  Future<List<Grade>> searchGrades(
    String teacherId, {
    String? query,
    GradeType? type,
    GradeStatus? status,
    String? courseId,
    String? studentId,
    DateTime? startDate,
    DateTime? endDate,
    bool? isPassing,
    double? minGrade,
    double? maxGrade,
  }) async {
    try {
      final db = await _databaseService.database;
      String whereClause = 'teacherId = ?';
      List<dynamic> whereArgs = [teacherId];

      if (query != null && query.isNotEmpty) {
        whereClause +=
            ' AND (studentName LIKE ? OR courseName LIKE ? OR assignmentName LIKE ?)';
        whereArgs.addAll(['%$query%', '%$query%', '%$query%']);
      }

      if (type != null) {
        whereClause += ' AND type = ?';
        whereArgs.add(type.name);
      }

      if (status != null) {
        whereClause += ' AND status = ?';
        whereArgs.add(status.name);
      }

      if (courseId != null) {
        whereClause += ' AND courseId = ?';
        whereArgs.add(courseId);
      }

      if (studentId != null) {
        whereClause += ' AND studentId = ?';
        whereArgs.add(studentId);
      }

      if (startDate != null) {
        whereClause += ' AND updatedAt >= ?';
        whereArgs.add(startDate.toIso8601String());
      }

      if (endDate != null) {
        whereClause += ' AND updatedAt <= ?';
        whereArgs.add(endDate.toIso8601String());
      }

      if (minGrade != null) {
        whereClause += ' AND numericValue >= ?';
        whereArgs.add(minGrade);
      }

      if (maxGrade != null) {
        whereClause += ' AND numericValue <= ?';
        whereArgs.add(maxGrade);
      }

      final List<Map<String, dynamic>> maps = await db.query(
        'grades',
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'updatedAt DESC',
      );

      List<Grade> grades = maps.map((map) => Grade.fromMap(map)).toList();

      if (isPassing != null) {
        grades = grades.where((grade) => grade.isPassing == isPassing).toList();
      }

      return grades;
    } catch (e) {
      print('Error searching grades: $e');
      return [];
    }
  }

  // Bulk Operations
  Future<bool> createMultipleGrades(List<Grade> grades) async {
    try {
      final db = await _databaseService.database;
      await db.transaction((txn) async {
        for (final grade in grades) {
          await txn.insert('grades', grade.toMap());
        }
      });
      return true;
    } catch (e) {
      print('Error creating multiple grades: $e');
      return false;
    }
  }

  Future<bool> updateMultipleGrades(List<Grade> grades) async {
    try {
      final db = await _databaseService.database;
      await db.transaction((txn) async {
        for (final grade in grades) {
          final updatedGrade = grade.copyWith(updatedAt: DateTime.now());
          await txn.update(
            'grades',
            updatedGrade.toMap(),
            where: 'id = ?',
            whereArgs: [grade.id],
          );
        }
      });
      return true;
    } catch (e) {
      print('Error updating multiple grades: $e');
      return false;
    }
  }

  Future<bool> publishGrades(List<String> gradeIds) async {
    try {
      final db = await _databaseService.database;
      final now = DateTime.now();
      await db.transaction((txn) async {
        for (final gradeId in gradeIds) {
          await txn.update(
            'grades',
            {
              'status': GradeStatus.published.name,
              'publishedAt': now.toIso8601String(),
              'updatedAt': now.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [gradeId],
          );
        }
      });
      return true;
    } catch (e) {
      print('Error publishing grades: $e');
      return false;
    }
  }

  // Statistics and Analytics
  Future<GradeStatistics> getGradeStatistics(String teacherId,
      {String? courseId}) async {
    try {
      // TODO: Grades table doesn't exist in current schema
      // Return empty statistics for now
      final grades = <Grade>[];
      final publishedGrades = grades.where((g) => g.isPublished).toList();
      final numericGrades = publishedGrades
          .where((g) => g.numericValue != null)
          .map((g) => g.percentage)
          .toList();

      // Calculate statistics
      final totalGrades = grades.length;
      final publishedCount = publishedGrades.length;
      final draftCount =
          grades.where((g) => g.status == GradeStatus.draft).length;
      final pendingCount =
          grades.where((g) => g.status == GradeStatus.pending_review).length;

      double average = 0.0;
      double median = 0.0;
      double standardDeviation = 0.0;

      if (numericGrades.isNotEmpty) {
        average = numericGrades.reduce((a, b) => a + b) / numericGrades.length;

        numericGrades.sort();
        final mid = numericGrades.length ~/ 2;
        median = numericGrades.length % 2 == 0
            ? (numericGrades[mid - 1] + numericGrades[mid]) / 2
            : numericGrades[mid];

        final variance = numericGrades
                .map((grade) => pow(grade - average, 2))
                .reduce((a, b) => a + b) /
            numericGrades.length;
        standardDeviation = sqrt(variance);
      }

      // Grade distribution
      final gradeDistribution = <String, int>{};
      for (final grade in publishedGrades) {
        final letter = grade.letterDisplayName;
        gradeDistribution[letter] = (gradeDistribution[letter] ?? 0) + 1;
      }

      // Type distribution
      final typeDistribution = <String, int>{};
      for (final grade in grades) {
        final type = grade.type.name;
        typeDistribution[type] = (typeDistribution[type] ?? 0) + 1;
      }

      // Category averages
      final categoryAverages = <String, double>{};
      final categoryGroups = <String, List<double>>{};
      for (final grade in publishedGrades) {
        if (grade.category != null && grade.numericValue != null) {
          categoryGroups.putIfAbsent(grade.category!, () => []);
          categoryGroups[grade.category!]!.add(grade.percentage);
        }
      }
      for (final entry in categoryGroups.entries) {
        categoryAverages[entry.key] =
            entry.value.reduce((a, b) => a + b) / entry.value.length;
      }

      // Top performers and needs attention
      final sortedGrades = List<Grade>.from(publishedGrades);
      sortedGrades.sort((a, b) => b.percentage.compareTo(a.percentage));
      final topPerformers = sortedGrades.take(5).toList();
      final needsAttention =
          publishedGrades.where((g) => g.percentage < 70).take(10).toList();

      final passingRate = publishedGrades.isEmpty
          ? 0.0
          : publishedGrades.where((g) => g.isPassing).length /
              publishedGrades.length;

      // Calculate improvement rate (simplified)
      final improvementRate = 0.0; // This would require historical data

      return GradeStatistics(
        totalGrades: totalGrades,
        publishedGrades: publishedCount,
        draftGrades: draftCount,
        pendingGrades: pendingCount,
        averageGrade: average,
        medianGrade: median,
        standardDeviation: standardDeviation,
        gradeDistribution: gradeDistribution,
        typeDistribution: typeDistribution,
        categoryAverages: categoryAverages,
        topPerformers: topPerformers,
        needsAttention: needsAttention,
        passingRate: passingRate,
        improvementRate: improvementRate,
      );
    } catch (e) {
      print('Error getting grade statistics: $e');
      return const GradeStatistics(
        totalGrades: 0,
        publishedGrades: 0,
        draftGrades: 0,
        pendingGrades: 0,
        averageGrade: 0.0,
        medianGrade: 0.0,
        standardDeviation: 0.0,
        gradeDistribution: {},
        typeDistribution: {},
        categoryAverages: {},
        topPerformers: [],
        needsAttention: [],
        passingRate: 0.0,
        improvementRate: 0.0,
      );
    }
  }

  // Grade Book Operations
  Future<Map<String, List<Grade>>> getGradeBook(String courseId) async {
    try {
      final grades = await getGradesByCourse(courseId);
      final gradeBook = <String, List<Grade>>{};

      for (final grade in grades) {
        gradeBook.putIfAbsent(grade.studentId, () => []);
        gradeBook[grade.studentId]!.add(grade);
      }

      // Sort grades for each student
      for (final studentGrades in gradeBook.values) {
        studentGrades.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
      }

      return gradeBook;
    } catch (e) {
      print('Error getting grade book: $e');
      return {};
    }
  }

  Future<double> calculateFinalGrade(String studentId, String courseId,
      {Map<String, double>? categoryWeights}) async {
    try {
      final grades = await searchGrades(
        '', // We'll need to modify this to work with course-based queries
        courseId: courseId,
        studentId: studentId,
        status: GradeStatus.published,
      );

      if (grades.isEmpty) return 0.0;

      if (categoryWeights != null && categoryWeights.isNotEmpty) {
        // Weighted calculation
        double totalWeight = 0.0;
        double weightedSum = 0.0;

        for (final entry in categoryWeights.entries) {
          final categoryGrades =
              grades.where((g) => g.category == entry.key).toList();
          if (categoryGrades.isNotEmpty) {
            final categoryAverage = categoryGrades
                    .map((g) => g.percentage)
                    .reduce((a, b) => a + b) /
                categoryGrades.length;
            weightedSum += categoryAverage * entry.value;
            totalWeight += entry.value;
          }
        }

        return totalWeight > 0 ? weightedSum / totalWeight : 0.0;
      } else {
        // Simple average
        return grades.map((g) => g.percentage).reduce((a, b) => a + b) /
            grades.length;
      }
    } catch (e) {
      print('Error calculating final grade: $e');
      return 0.0;
    }
  }

  // Import/Export Operations
  Future<bool> importGradesFromCSV(String csvData, String teacherId) async {
    try {
      final lines = csvData.split('\n');
      if (lines.isEmpty) return false;

      final headers = lines.first.split(',').map((h) => h.trim()).toList();
      final grades = <Grade>[];

      for (int i = 1; i < lines.length; i++) {
        if (lines[i].trim().isEmpty) continue;

        final values = lines[i].split(',').map((v) => v.trim()).toList();
        if (values.length != headers.length) continue;

        final gradeData = <String, String>{};
        for (int j = 0; j < headers.length; j++) {
          gradeData[headers[j]] = values[j];
        }

        // Create Grade object from CSV data
        final grade = Grade(
          id: 'grade_${DateTime.now().millisecondsSinceEpoch}_$i',
          studentId: gradeData['studentId'] ?? '',
          studentName: gradeData['studentName'] ?? '',
          teacherId: teacherId,
          courseId: gradeData['courseId'] ?? '',
          courseName: gradeData['courseName'] ?? '',
          assignmentId: gradeData['assignmentId'],
          assignmentName: gradeData['assignmentName'],
          type: GradeType.values.firstWhere(
            (e) => e.name == gradeData['type'],
            orElse: () => GradeType.assignment,
          ),
          status: GradeStatus.draft,
          scale: GradingScale.percentage,
          numericValue: double.tryParse(gradeData['numericValue'] ?? ''),
          maxPoints: double.tryParse(gradeData['maxPoints'] ?? '100') ?? 100.0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        grades.add(grade);
      }

      return await createMultipleGrades(grades);
    } catch (e) {
      print('Error importing grades from CSV: $e');
      return false;
    }
  }

  Future<String> exportGradesToCSV(List<Grade> grades) async {
    try {
      final headers = [
        'id',
        'studentId',
        'studentName',
        'courseId',
        'courseName',
        'assignmentName',
        'type',
        'status',
        'numericValue',
        'maxPoints',
        'percentage',
        'letterGrade',
        'feedback',
        'createdAt',
        'updatedAt'
      ];

      final csvLines = <String>[headers.join(',')];

      for (final grade in grades) {
        final row = [
          grade.id,
          grade.studentId,
          grade.studentName,
          grade.courseId,
          grade.courseName,
          grade.assignmentName ?? '',
          grade.type.name,
          grade.status.name,
          grade.numericValue?.toString() ?? '',
          grade.maxPoints.toString(),
          grade.percentage.toStringAsFixed(2),
          grade.letterDisplayName,
          grade.feedback ?? '',
          grade.createdAt.toIso8601String(),
          grade.updatedAt.toIso8601String(),
        ];
        csvLines.add(row.join(','));
      }

      return csvLines.join('\n');
    } catch (e) {
      print('Error exporting grades to CSV: $e');
      return '';
    }
  }

  // Sample Data Creation
  Future<bool> createSampleGrades(String teacherId) async {
    try {
      final sampleGrades = <Grade>[];
      final now = DateTime.now();
      final random = Random();

      final students = [
        'Alice Johnson',
        'Bob Smith',
        'Carol Davis',
        'David Wilson',
        'Emma Brown',
        'Frank Miller',
        'Grace Lee',
        'Henry Taylor',
        'Ivy Chen',
        'Jack Anderson'
      ];

      final courses = [
        {'id': 'course_1', 'name': 'Mathematics 101'},
        {'id': 'course_2', 'name': 'English Literature'},
        {'id': 'course_3', 'name': 'Computer Science'},
      ];

      final assignments = [
        'Assignment 1',
        'Quiz 1',
        'Midterm Exam',
        'Project 1',
        'Assignment 2',
        'Quiz 2',
        'Final Exam',
        'Lab Report'
      ];

      for (int i = 0; i < 50; i++) {
        final student = students[random.nextInt(students.length)];
        final course = courses[random.nextInt(courses.length)];
        final assignment = assignments[random.nextInt(assignments.length)];
        final score = 60 + random.nextDouble() * 40; // 60-100 range

        final grade = Grade(
          id: 'grade_sample_${now.millisecondsSinceEpoch}_$i',
          studentId: 'student_${student.toLowerCase().replaceAll(' ', '_')}',
          studentName: student,
          teacherId: teacherId,
          courseId: course['id']!,
          courseName: course['name']!,
          assignmentId:
              'assign_${assignment.toLowerCase().replaceAll(' ', '_')}',
          assignmentName: assignment,
          type: assignment.contains('Quiz')
              ? GradeType.quiz
              : assignment.contains('Exam')
                  ? GradeType.exam
                  : assignment.contains('Project')
                      ? GradeType.project
                      : assignment.contains('Lab')
                          ? GradeType.lab
                          : GradeType.assignment,
          status: random.nextBool() ? GradeStatus.published : GradeStatus.draft,
          scale: GradingScale.percentage,
          numericValue: score,
          maxPoints: 100.0,
          weight: random.nextDouble() * 0.3 + 0.1, // 0.1-0.4 weight
          feedback: random.nextBool() ? 'Good work! Keep it up.' : null,
          category: assignment.contains('Quiz')
              ? 'Quizzes'
              : assignment.contains('Exam')
                  ? 'Exams'
                  : assignment.contains('Project')
                      ? 'Projects'
                      : 'Assignments',
          createdAt: now.subtract(Duration(days: random.nextInt(30))),
          updatedAt: now.subtract(Duration(days: random.nextInt(7))),
          gradedAt: now.subtract(Duration(days: random.nextInt(5))),
          publishedAt: random.nextBool()
              ? now.subtract(Duration(days: random.nextInt(3)))
              : null,
        );

        sampleGrades.add(grade);
      }

      return await createMultipleGrades(sampleGrades);
    } catch (e) {
      print('Error creating sample grades: $e');
      return false;
    }
  }
}
