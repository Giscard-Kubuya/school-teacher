import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/assignment.dart';
import '../services/database_service.dart';
import '../sync/assignment_sync_service.dart';

class AssignmentService {
  static final AssignmentService _instance = AssignmentService._internal();
  factory AssignmentService() => _instance;
  AssignmentService._internal();

  static AssignmentService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final AssignmentSyncService _syncService = AssignmentSyncService.instance;

  /// Create a new assignment (with sync support)
  Future<String> createAssignment(Assignment assignment) async {
    debugPrint('📝 AssignmentService: Creating assignment ${assignment.title}');

    // Use sync service to create assignment with sync metadata
    return await _syncService.createAssignmentWithSync(assignment);
  }

  /// Get assignments by teacher ID
  Future<List<Assignment>> getAssignmentsByTeacher(String teacherId) async {
    final db = await _database.database;
    final maps = await db.query(
      'assignments',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Assignment.fromMap(map)).toList();
  }

  /// Get assignments by course ID
  Future<List<Assignment>> getAssignmentsByCourse(String courseId) async {
    final db = await _database.database;
    final maps = await db.query(
      'assignments',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'due_date ASC',
    );
    return maps.map((map) => Assignment.fromMap(map)).toList();
  }

  /// Get assignment by ID
  Future<Assignment?> getAssignmentById(String assignmentId) async {
    final db = await _database.database;
    final maps = await db.query(
      'assignments',
      where: 'id = ?',
      whereArgs: [assignmentId],
    );
    return maps.isNotEmpty ? Assignment.fromMap(maps.first) : null;
  }

  /// Update assignment (with sync support)
  Future<void> updateAssignment(Assignment assignment) async {
    debugPrint('📝 AssignmentService: Updating assignment ${assignment.id}');

    // Use sync service to update assignment with sync metadata
    await _syncService.updateAssignmentWithSync(assignment);
  }

  /// Delete assignment (with sync support - soft delete)
  Future<void> deleteAssignment(String assignmentId) async {
    debugPrint('📝 AssignmentService: Deleting assignment $assignmentId');

    // Use sync service to delete assignment with sync metadata (soft delete)
    await _syncService.deleteAssignmentWithSync(assignmentId);
  }

  /// Search assignments by teacher
  Future<List<Assignment>> searchAssignments(
      String teacherId, String query) async {
    final allAssignments = await getAssignmentsByTeacher(teacherId);

    if (query.isEmpty) return allAssignments;

    return allAssignments.where((assignment) {
      return assignment.title.toLowerCase().contains(query.toLowerCase()) ||
          (assignment.description
                  ?.toLowerCase()
                  .contains(query.toLowerCase()) ??
              false);
    }).toList();
  }

  /// Get assignment statistics
  Future<Map<String, dynamic>> getAssignmentStats(String teacherId) async {
    debugPrint(
        '📊 AssignmentService: Getting assignment stats for teacher $teacherId');

    final db = await _database.database;

    // Get total assignments count
    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM assignments WHERE teacher_id = ?',
      [teacherId],
    );
    final total = totalResult.first['count'] as int;

    // Get assignments by status
    final now = DateTime.now();
    final assignments = await getAssignmentsByTeacher(teacherId);

    int active = 0;
    int completed = 0;
    int overdue = 0;

    for (var assignment in assignments) {
      final dueDate = assignment.dueDate;

      // Check if assignment is overdue (due date has passed)
      if (dueDate.isBefore(now)) {
        overdue++;
      } else if (dueDate.isAfter(now)) {
        // Assignment is active (not yet due)
        active++;
      } else {
        // Assignment due today - consider active
        active++;
      }
    }

    // Completed assignments are those that have been fully graded
    // For now, we'll consider this as assignments that are not active or overdue
    completed = total - active - overdue;
    if (completed < 0) completed = 0;

    debugPrint(
        '📊 Assignment stats: Total=$total, Active=$active, Completed=$completed, Overdue=$overdue');

    return {
      'total': total,
      'active': active,
      'completed': completed,
      'overdue': overdue,
      // Also include the keys that the UI expects
      'totalAssignments': total,
      'publishedAssignments':
          active + completed, // published = active + completed
      'needingGrading': active, // active assignments need grading
      'overdueAssignments': overdue,
    };
  }

  /// Create sample assignment data
  Future<bool> createSampleAssignmentData(String teacherId) async {
    // TODO: Implement sample data creation
    return true;
  }

  /// Get submissions by assignment
  Future<List<AssignmentSubmission>> getSubmissionsByAssignment(
      String assignmentId) async {
    // TODO: Implement submissions retrieval
    return [];
  }

  /// Get assignment statistics
  Future<AssignmentStatistics> getAssignmentStatistics(
      String assignmentId) async {
    // TODO: Implement assignment statistics
    return AssignmentStatistics(
      assignmentId: assignmentId,
      totalStudents: 0,
      submittedCount: 0,
      gradedCount: 0,
      lateSubmissions: 0,
      averageGrade: 0.0,
      highestGrade: 0.0,
      lowestGrade: 0.0,
      averageTimeSpent: const Duration(minutes: 0),
      gradeDistribution: const {},
      lastUpdated: DateTime.now(),
    );
  }

  /// Grade submission
  Future<void> gradeSubmission(
      String submissionId, double grade, String? feedback,
      [dynamic rubric]) async {
    // TODO: Implement submission grading
  }

  /// Auto-grade submission
  Future<void> autoGradeSubmission(String submissionId) async {
    // TODO: Implement auto-grading
  }

  /// Update submission
  Future<void> updateSubmission(dynamic submission) async {
    // TODO: Implement submission update
  }

  /// Generate unique assignment ID
  String generateAssignmentId() {
    return 'assignment_${DateTime.now().millisecondsSinceEpoch}';
  }
}
