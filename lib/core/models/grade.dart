import 'package:flutter/material.dart';

enum GradeType {
  assignment,
  quiz,
  exam,
  project,
  participation,
  homework,
  lab,
  midterm,
  final_exam,
  extra_credit,
  attendance,
  presentation,
  discussion,
  portfolio,
  other,
}

extension GradeTypeExtension on GradeType {
  String get displayName {
    switch (this) {
      case GradeType.assignment:
        return 'Assignment';
      case GradeType.quiz:
        return 'Quiz';
      case GradeType.exam:
        return 'Exam';
      case GradeType.project:
        return 'Project';
      case GradeType.participation:
        return 'Participation';
      case GradeType.homework:
        return 'Homework';
      case GradeType.lab:
        return 'Lab';
      case GradeType.midterm:
        return 'Midterm';
      case GradeType.final_exam:
        return 'Final Exam';
      case GradeType.extra_credit:
        return 'Extra Credit';
      case GradeType.attendance:
        return 'Attendance';
      case GradeType.presentation:
        return 'Presentation';
      case GradeType.discussion:
        return 'Discussion';
      case GradeType.portfolio:
        return 'Portfolio';
      case GradeType.other:
        return 'Other';
    }
  }
}

enum GradeStatus {
  draft,
  published,
  locked,
  pending_review,
  finalized,
  disputed,
  archived,
}

extension GradeStatusExtension on GradeStatus {
  String get displayName {
    switch (this) {
      case GradeStatus.draft:
        return 'Draft';
      case GradeStatus.published:
        return 'Published';
      case GradeStatus.locked:
        return 'Locked';
      case GradeStatus.pending_review:
        return 'Pending Review';
      case GradeStatus.finalized:
        return 'Finalized';
      case GradeStatus.disputed:
        return 'Disputed';
      case GradeStatus.archived:
        return 'Archived';
    }
  }
}

enum GradingScale {
  percentage, // 0-100%
  letter, // A, B, C, D, F
  gpa, // 4.0 scale
  points, // Raw points
  pass_fail, // Pass/Fail
  rubric, // Rubric-based
  custom, // Custom scale
}

extension GradingScaleExtension on GradingScale {
  String get displayName {
    switch (this) {
      case GradingScale.percentage:
        return 'Percentage (0-100%)';
      case GradingScale.letter:
        return 'Letter Grade (A-F)';
      case GradingScale.gpa:
        return 'GPA (4.0 Scale)';
      case GradingScale.points:
        return 'Points';
      case GradingScale.pass_fail:
        return 'Pass/Fail';
      case GradingScale.rubric:
        return 'Rubric-based';
      case GradingScale.custom:
        return 'Custom Scale';
    }
  }
}

enum LetterGrade {
  a_plus,
  a,
  a_minus,
  b_plus,
  b,
  b_minus,
  c_plus,
  c,
  c_minus,
  d_plus,
  d,
  d_minus,
  f,
}

class Grade {
  final String id;
  final String studentId;
  final String studentName;
  final String teacherId;
  final String courseId;
  final String courseName;
  final String? assignmentId;
  final String? assignmentName;

  // Grade Information
  final GradeType type;
  final GradeStatus status;
  final GradingScale scale;
  final double? numericValue;
  final LetterGrade? letterValue;
  final double maxPoints;
  final double? weight;
  final bool isExtraCredit;

  // Grading Details
  final String? rubricId;
  final Map<String, double>? rubricScores;
  final String? feedback;
  final String? privateNotes;
  final List<String> attachments;
  final Map<String, dynamic>? metadata;

  // Timestamps
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? gradedAt;
  final DateTime? publishedAt;
  final DateTime? dueDate;
  final DateTime? submittedAt;

  // Additional Properties
  final String? category;
  final List<String> tags;
  final bool isLate;
  final double? latePenalty;
  final bool isExcused;
  final String? excusedReason;
  final bool isDropped;
  final String? droppedReason;

  // Analytics
  final int? submissionAttempts;
  final Duration? timeSpent;
  final double? improvement;
  final String? trend;

  const Grade({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.teacherId,
    required this.courseId,
    required this.courseName,
    this.assignmentId,
    this.assignmentName,
    required this.type,
    required this.status,
    required this.scale,
    this.numericValue,
    this.letterValue,
    required this.maxPoints,
    this.weight,
    this.isExtraCredit = false,
    this.rubricId,
    this.rubricScores,
    this.feedback,
    this.privateNotes,
    this.attachments = const [],
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
    this.gradedAt,
    this.publishedAt,
    this.dueDate,
    this.submittedAt,
    this.category,
    this.tags = const [],
    this.isLate = false,
    this.latePenalty,
    this.isExcused = false,
    this.excusedReason,
    this.isDropped = false,
    this.droppedReason,
    this.submissionAttempts,
    this.timeSpent,
    this.improvement,
    this.trend,
  });

  // Computed Properties
  double get percentage {
    if (numericValue == null || maxPoints == 0) return 0.0;
    return (numericValue! / maxPoints) * 100;
  }

  double get gpaValue {
    switch (letterValue) {
      case LetterGrade.a_plus:
      case LetterGrade.a:
        return 4.0;
      case LetterGrade.a_minus:
        return 3.7;
      case LetterGrade.b_plus:
        return 3.3;
      case LetterGrade.b:
        return 3.0;
      case LetterGrade.b_minus:
        return 2.7;
      case LetterGrade.c_plus:
        return 2.3;
      case LetterGrade.c:
        return 2.0;
      case LetterGrade.c_minus:
        return 1.7;
      case LetterGrade.d_plus:
        return 1.3;
      case LetterGrade.d:
        return 1.0;
      case LetterGrade.d_minus:
        return 0.7;
      case LetterGrade.f:
        return 0.0;
      default:
        if (numericValue != null) {
          if (percentage >= 97) return 4.0;
          if (percentage >= 93) return 4.0;
          if (percentage >= 90) return 3.7;
          if (percentage >= 87) return 3.3;
          if (percentage >= 83) return 3.0;
          if (percentage >= 80) return 2.7;
          if (percentage >= 77) return 2.3;
          if (percentage >= 73) return 2.0;
          if (percentage >= 70) return 1.7;
          if (percentage >= 67) return 1.3;
          if (percentage >= 65) return 1.0;
          if (percentage >= 60) return 0.7;
          return 0.0;
        }
        return 0.0;
    }
  }

  bool get isPassing {
    switch (scale) {
      case GradingScale.percentage:
        return percentage >= 60.0;
      case GradingScale.letter:
        return letterValue != LetterGrade.f;
      case GradingScale.gpa:
        return gpaValue >= 2.0;
      case GradingScale.pass_fail:
        return numericValue != null && numericValue! > 0;
      default:
        return percentage >= 60.0;
    }
  }

  bool get isPublished => status == GradeStatus.published || status == GradeStatus.finalized;

  bool get isEditable => status == GradeStatus.draft || status == GradeStatus.pending_review;

  String get displayValue {
    switch (scale) {
      case GradingScale.percentage:
        return '${percentage.toStringAsFixed(1)}%';
      case GradingScale.letter:
        return letterDisplayName;
      case GradingScale.gpa:
        return gpaValue.toStringAsFixed(2);
      case GradingScale.points:
        return '${numericValue?.toStringAsFixed(1) ?? '0'}/${maxPoints.toStringAsFixed(1)}';
      case GradingScale.pass_fail:
        return isPassing ? 'Pass' : 'Fail';
      default:
        return '${percentage.toStringAsFixed(1)}%';
    }
  }

  String get letterDisplayName {
    switch (letterValue) {
      case LetterGrade.a_plus:
        return 'A+';
      case LetterGrade.a:
        return 'A';
      case LetterGrade.a_minus:
        return 'A-';
      case LetterGrade.b_plus:
        return 'B+';
      case LetterGrade.b:
        return 'B';
      case LetterGrade.b_minus:
        return 'B-';
      case LetterGrade.c_plus:
        return 'C+';
      case LetterGrade.c:
        return 'C';
      case LetterGrade.c_minus:
        return 'C-';
      case LetterGrade.d_plus:
        return 'D+';
      case LetterGrade.d:
        return 'D';
      case LetterGrade.d_minus:
        return 'D-';
      case LetterGrade.f:
        return 'F';
      default:
        return _getLetterFromPercentage();
    }
  }

  String _getLetterFromPercentage() {
    if (percentage >= 97) return 'A+';
    if (percentage >= 93) return 'A';
    if (percentage >= 90) return 'A-';
    if (percentage >= 87) return 'B+';
    if (percentage >= 83) return 'B';
    if (percentage >= 80) return 'B-';
    if (percentage >= 77) return 'C+';
    if (percentage >= 73) return 'C';
    if (percentage >= 70) return 'C-';
    if (percentage >= 67) return 'D+';
    if (percentage >= 65) return 'D';
    if (percentage >= 60) return 'D-';
    return 'F';
  }

  String get typeDisplayName {
    switch (type) {
      case GradeType.assignment:
        return 'Assignment';
      case GradeType.quiz:
        return 'Quiz';
      case GradeType.exam:
        return 'Exam';
      case GradeType.project:
        return 'Project';
      case GradeType.participation:
        return 'Participation';
      case GradeType.homework:
        return 'Homework';
      case GradeType.lab:
        return 'Lab';
      case GradeType.midterm:
        return 'Midterm';
      case GradeType.final_exam:
        return 'Final Exam';
      case GradeType.extra_credit:
        return 'Extra Credit';
      case GradeType.attendance:
        return 'Attendance';
      case GradeType.presentation:
        return 'Presentation';
      case GradeType.discussion:
        return 'Discussion';
      case GradeType.portfolio:
        return 'Portfolio';
      case GradeType.other:
        return 'Other';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case GradeStatus.draft:
        return 'Draft';
      case GradeStatus.published:
        return 'Published';
      case GradeStatus.locked:
        return 'Locked';
      case GradeStatus.pending_review:
        return 'Pending Review';
      case GradeStatus.finalized:
        return 'Finalized';
      case GradeStatus.disputed:
        return 'Disputed';
      case GradeStatus.archived:
        return 'Archived';
    }
  }

  Color get statusColor {
    switch (status) {
      case GradeStatus.draft:
        return Colors.grey;
      case GradeStatus.published:
        return Colors.blue;
      case GradeStatus.locked:
        return Colors.orange;
      case GradeStatus.pending_review:
        return Colors.amber;
      case GradeStatus.finalized:
        return Colors.green;
      case GradeStatus.disputed:
        return Colors.red;
      case GradeStatus.archived:
        return Colors.grey.shade600;
    }
  }

  Color get gradeColor {
    if (!isPassing) return Colors.red;
    if (percentage >= 90) return Colors.green;
    if (percentage >= 80) return Colors.lightGreen;
    if (percentage >= 70) return Colors.orange;
    return Colors.deepOrange;
  }

  // Factory constructors
  factory Grade.fromMap(Map<String, dynamic> map) {
    return Grade(
      id: map['id'] ?? '',
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      teacherId: map['teacherId'] ?? '',
      courseId: map['courseId'] ?? '',
      courseName: map['courseName'] ?? '',
      assignmentId: map['assignmentId'],
      assignmentName: map['assignmentName'],
      type: GradeType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => GradeType.assignment,
      ),
      status: GradeStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => GradeStatus.draft,
      ),
      scale: GradingScale.values.firstWhere(
        (e) => e.name == map['scale'],
        orElse: () => GradingScale.percentage,
      ),
      numericValue: map['numericValue']?.toDouble(),
      letterValue: map['letterValue'] != null
          ? LetterGrade.values.firstWhere(
              (e) => e.name == map['letterValue'],
              orElse: () => LetterGrade.f,
            )
          : null,
      maxPoints: map['maxPoints']?.toDouble() ?? 100.0,
      weight: map['weight']?.toDouble(),
      isExtraCredit: map['isExtraCredit'] ?? false,
      rubricId: map['rubricId'],
      rubricScores: map['rubricScores'] != null
          ? Map<String, double>.from(map['rubricScores'])
          : null,
      feedback: map['feedback'],
      privateNotes: map['privateNotes'],
      attachments: List<String>.from(map['attachments'] ?? []),
      metadata: map['metadata'],
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
      gradedAt: map['gradedAt'] != null ? DateTime.parse(map['gradedAt']) : null,
      publishedAt: map['publishedAt'] != null ? DateTime.parse(map['publishedAt']) : null,
      dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      submittedAt: map['submittedAt'] != null ? DateTime.parse(map['submittedAt']) : null,
      category: map['category'],
      tags: List<String>.from(map['tags'] ?? []),
      isLate: map['isLate'] ?? false,
      latePenalty: map['latePenalty']?.toDouble(),
      isExcused: map['isExcused'] ?? false,
      excusedReason: map['excusedReason'],
      isDropped: map['isDropped'] ?? false,
      droppedReason: map['droppedReason'],
      submissionAttempts: map['submissionAttempts'],
      timeSpent: map['timeSpent'] != null ? Duration(seconds: map['timeSpent']) : null,
      improvement: map['improvement']?.toDouble(),
      trend: map['trend'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'teacherId': teacherId,
      'courseId': courseId,
      'courseName': courseName,
      'assignmentId': assignmentId,
      'assignmentName': assignmentName,
      'type': type.name,
      'status': status.name,
      'scale': scale.name,
      'numericValue': numericValue,
      'letterValue': letterValue?.name,
      'maxPoints': maxPoints,
      'weight': weight,
      'isExtraCredit': isExtraCredit,
      'rubricId': rubricId,
      'rubricScores': rubricScores,
      'feedback': feedback,
      'privateNotes': privateNotes,
      'attachments': attachments,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'gradedAt': gradedAt?.toIso8601String(),
      'publishedAt': publishedAt?.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'submittedAt': submittedAt?.toIso8601String(),
      'category': category,
      'tags': tags,
      'isLate': isLate,
      'latePenalty': latePenalty,
      'isExcused': isExcused,
      'excusedReason': excusedReason,
      'isDropped': isDropped,
      'droppedReason': droppedReason,
      'submissionAttempts': submissionAttempts,
      'timeSpent': timeSpent?.inSeconds,
      'improvement': improvement,
      'trend': trend,
    };
  }

  Grade copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? teacherId,
    String? courseId,
    String? courseName,
    String? assignmentId,
    String? assignmentName,
    GradeType? type,
    GradeStatus? status,
    GradingScale? scale,
    double? numericValue,
    LetterGrade? letterValue,
    double? maxPoints,
    double? weight,
    bool? isExtraCredit,
    String? rubricId,
    Map<String, double>? rubricScores,
    String? feedback,
    String? privateNotes,
    List<String>? attachments,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? gradedAt,
    DateTime? publishedAt,
    DateTime? dueDate,
    DateTime? submittedAt,
    String? category,
    List<String>? tags,
    bool? isLate,
    double? latePenalty,
    bool? isExcused,
    String? excusedReason,
    bool? isDropped,
    String? droppedReason,
    int? submissionAttempts,
    Duration? timeSpent,
    double? improvement,
    String? trend,
  }) {
    return Grade(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      teacherId: teacherId ?? this.teacherId,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      assignmentId: assignmentId ?? this.assignmentId,
      assignmentName: assignmentName ?? this.assignmentName,
      type: type ?? this.type,
      status: status ?? this.status,
      scale: scale ?? this.scale,
      numericValue: numericValue ?? this.numericValue,
      letterValue: letterValue ?? this.letterValue,
      maxPoints: maxPoints ?? this.maxPoints,
      weight: weight ?? this.weight,
      isExtraCredit: isExtraCredit ?? this.isExtraCredit,
      rubricId: rubricId ?? this.rubricId,
      rubricScores: rubricScores ?? this.rubricScores,
      feedback: feedback ?? this.feedback,
      privateNotes: privateNotes ?? this.privateNotes,
      attachments: attachments ?? this.attachments,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      gradedAt: gradedAt ?? this.gradedAt,
      publishedAt: publishedAt ?? this.publishedAt,
      dueDate: dueDate ?? this.dueDate,
      submittedAt: submittedAt ?? this.submittedAt,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      isLate: isLate ?? this.isLate,
      latePenalty: latePenalty ?? this.latePenalty,
      isExcused: isExcused ?? this.isExcused,
      excusedReason: excusedReason ?? this.excusedReason,
      isDropped: isDropped ?? this.isDropped,
      droppedReason: droppedReason ?? this.droppedReason,
      submissionAttempts: submissionAttempts ?? this.submissionAttempts,
      timeSpent: timeSpent ?? this.timeSpent,
      improvement: improvement ?? this.improvement,
      trend: trend ?? this.trend,
    );
  }
}

// Grade Statistics and Analytics
class GradeStatistics {
  final int totalGrades;
  final int publishedGrades;
  final int draftGrades;
  final int pendingGrades;
  final double averageGrade;
  final double medianGrade;
  final double standardDeviation;
  final Map<String, int> gradeDistribution;
  final Map<String, int> typeDistribution;
  final Map<String, double> categoryAverages;
  final List<Grade> topPerformers;
  final List<Grade> needsAttention;
  final double passingRate;
  final double improvementRate;

  const GradeStatistics({
    required this.totalGrades,
    required this.publishedGrades,
    required this.draftGrades,
    required this.pendingGrades,
    required this.averageGrade,
    required this.medianGrade,
    required this.standardDeviation,
    required this.gradeDistribution,
    required this.typeDistribution,
    required this.categoryAverages,
    required this.topPerformers,
    required this.needsAttention,
    required this.passingRate,
    required this.improvementRate,
  });
}

// Grade Book Configuration
class GradeBookSettings {
  final String id;
  final String courseId;
  final GradingScale defaultScale;
  final Map<String, double> categoryWeights;
  final bool dropLowestGrade;
  final int dropCount;
  final bool allowExtraCredit;
  final double extraCreditCap;
  final bool roundFinalGrades;
  final bool showStudentNames;
  final bool showStatistics;
  final List<String> visibleColumns;
  final Map<String, dynamic> customSettings;

  const GradeBookSettings({
    required this.id,
    required this.courseId,
    required this.defaultScale,
    required this.categoryWeights,
    this.dropLowestGrade = false,
    this.dropCount = 0,
    this.allowExtraCredit = true,
    this.extraCreditCap = 10.0,
    this.roundFinalGrades = true,
    this.showStudentNames = true,
    this.showStatistics = true,
    this.visibleColumns = const [],
    this.customSettings = const {},
  });
}