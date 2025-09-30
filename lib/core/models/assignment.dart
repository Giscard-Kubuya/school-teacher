import 'package:equatable/equatable.dart';

class Assignment extends Equatable {
  final String id;
  final String teacherId;
  final String courseId;
  final String? courseName;
  final String title;
  final String? description;
  final String? instructions;
  final AssignmentType type;
  final AssignmentStatus status;
  final DateTime createdAt;
  final DateTime dueDate;
  final DateTime? startDate;
  final DateTime updatedAt;
  final double maxPoints;
  final double passingGrade;
  final int estimatedMinutes;
  final bool allowLateSubmissions;
  final double? latePenaltyPercentage;
  final List<String> attachments;
  final List<String> allowedFileTypes;
  final int? maxFileSize; // in MB
  final bool requiresSubmissionFile;
  final bool allowMultipleAttempts;
  final int? maxAttempts;
  final AssignmentPriority priority;
  final List<String> tags;
  final String? rubricId;
  final bool isPublished;
  final bool enablePeerReview;
  final int? peerReviewCount;
  final List<AssignmentQuestion> questions;
  final GradingMethod gradingMethod;
  final bool autoGrade;
  final String? externalUrl;
  final AssignmentVisibility visibility;
  final List<String> groupIds;
  final bool enableDiscussion;
  final String? discussionPrompt;

  const Assignment({
    required this.id,
    required this.teacherId,
    required this.courseId,
    this.courseName,
    required this.title,
    this.description,
    this.instructions,
    required this.type,
    this.status = AssignmentStatus.draft,
    required this.createdAt,
    required this.dueDate,
    this.startDate,
    required this.updatedAt,
    this.maxPoints = 100.0,
    this.passingGrade = 60.0,
    this.estimatedMinutes = 60,
    this.allowLateSubmissions = true,
    this.latePenaltyPercentage,
    this.attachments = const [],
    this.allowedFileTypes = const [],
    this.maxFileSize,
    this.requiresSubmissionFile = false,
    this.allowMultipleAttempts = false,
    this.maxAttempts,
    this.priority = AssignmentPriority.medium,
    this.tags = const [],
    this.rubricId,
    this.isPublished = false,
    this.enablePeerReview = false,
    this.peerReviewCount,
    this.questions = const [],
    this.gradingMethod = GradingMethod.points,
    this.autoGrade = false,
    this.externalUrl,
    this.visibility = AssignmentVisibility.course,
    this.groupIds = const [],
    this.enableDiscussion = false,
    this.discussionPrompt,
  });

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      courseId: map['course_id'] as String,
      courseName: map['course_name'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      instructions: map['instructions'] as String?,
      type: AssignmentType.values.firstWhere(
        (t) => t.name == (map['type'] as String),
        orElse: () => AssignmentType.essay,
      ),
      status: AssignmentStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String?),
        orElse: () => AssignmentStatus.draft,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
      dueDate: DateTime.parse(map['due_date'] as String),
      startDate: map['start_date'] != null ? DateTime.parse(map['start_date'] as String) : null,
      updatedAt: DateTime.parse(map['updated_at'] as String),
      maxPoints: _parseDouble(map['max_points']) ?? 100.0,
      passingGrade: _parseDouble(map['passing_grade']) ?? 60.0,
      estimatedMinutes: (map['estimated_minutes'] as int?) ?? 60,
      allowLateSubmissions: _parseBool(map['allow_late_submissions']),
      latePenaltyPercentage: (map['late_penalty_percentage'] as num?)?.toDouble(),
      attachments: (map['attachments'] as String?)
              ?.split(',')
              .where((att) => att.isNotEmpty)
              .toList() ??
          [],
      allowedFileTypes: (map['allowed_file_types'] as String?)
              ?.split(',')
              .where((type) => type.isNotEmpty)
              .toList() ??
          [],
      maxFileSize: map['max_file_size'] as int?,
      requiresSubmissionFile: _parseBool(map['requires_submission_file']),
      allowMultipleAttempts: _parseBool(map['allow_multiple_attempts']),
      maxAttempts: map['max_attempts'] as int?,
      priority: AssignmentPriority.values.firstWhere(
        (p) => p.name == (map['priority'] as String?),
        orElse: () => AssignmentPriority.medium,
      ),
      tags: (map['tags'] as String?)
              ?.split(',')
              .where((tag) => tag.isNotEmpty)
              .toList() ??
          [],
      rubricId: map['rubric_id'] as String?,
      isPublished: _parseBool(map['is_published']),
      enablePeerReview: _parseBool(map['enable_peer_review']),
      peerReviewCount: map['peer_review_count'] as int?,
      questions: [], // TODO: Parse questions from JSON
      gradingMethod: GradingMethod.values.firstWhere(
        (g) => g.name == (map['grading_method'] as String?),
        orElse: () => GradingMethod.points,
      ),
      autoGrade: _parseBool(map['auto_grade']),
      externalUrl: map['external_url'] as String?,
      visibility: AssignmentVisibility.values.firstWhere(
        (v) => v.name == (map['visibility'] as String?),
        orElse: () => AssignmentVisibility.course,
      ),
      groupIds: (map['group_ids'] as String?)
              ?.split(',')
              .where((id) => id.isNotEmpty)
              .toList() ??
          [],
      enableDiscussion: _parseBool(map['enable_discussion']),
      discussionPrompt: map['discussion_prompt'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'course_id': courseId,
      'course_name': courseName,
      'title': title,
      'description': description,
      'instructions': instructions,
      'type': type.name,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'due_date': dueDate.toIso8601String(),
      'start_date': startDate?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'max_points': maxPoints,
      'passing_grade': passingGrade,
      'estimated_minutes': estimatedMinutes,
      'allow_late_submissions': allowLateSubmissions ? 1 : 0,
      'late_penalty_percentage': latePenaltyPercentage,
      'attachments': attachments.join(','),
      'allowed_file_types': allowedFileTypes.join(','),
      'max_file_size': maxFileSize,
      'requires_submission_file': requiresSubmissionFile ? 1 : 0,
      'allow_multiple_attempts': allowMultipleAttempts ? 1 : 0,
      'max_attempts': maxAttempts,
      'priority': priority.name,
      'tags': tags.join(','),
      'rubric_id': rubricId,
      'is_published': isPublished ? 1 : 0,
      'enable_peer_review': enablePeerReview ? 1 : 0,
      'peer_review_count': peerReviewCount,
      'questions': '', // TODO: Serialize questions to JSON
      'grading_method': gradingMethod.name,
      'auto_grade': autoGrade ? 1 : 0,
      'external_url': externalUrl,
      'visibility': visibility.name,
      'group_ids': groupIds.join(','),
      'enable_discussion': enableDiscussion ? 1 : 0,
      'discussion_prompt': discussionPrompt,
    };
  }

  Assignment copyWith({
    String? id,
    String? teacherId,
    String? courseId,
    String? courseName,
    String? title,
    String? description,
    String? instructions,
    AssignmentType? type,
    AssignmentStatus? status,
    DateTime? createdAt,
    DateTime? dueDate,
    DateTime? startDate,
    DateTime? updatedAt,
    double? maxPoints,
    double? passingGrade,
    int? estimatedMinutes,
    bool? allowLateSubmissions,
    double? latePenaltyPercentage,
    List<String>? attachments,
    List<String>? allowedFileTypes,
    int? maxFileSize,
    bool? requiresSubmissionFile,
    bool? allowMultipleAttempts,
    int? maxAttempts,
    AssignmentPriority? priority,
    List<String>? tags,
    String? rubricId,
    bool? isPublished,
    bool? enablePeerReview,
    int? peerReviewCount,
    List<AssignmentQuestion>? questions,
    GradingMethod? gradingMethod,
    bool? autoGrade,
    String? externalUrl,
    AssignmentVisibility? visibility,
    List<String>? groupIds,
    bool? enableDiscussion,
    String? discussionPrompt,
  }) {
    return Assignment(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      title: title ?? this.title,
      description: description ?? this.description,
      instructions: instructions ?? this.instructions,
      type: type ?? this.type,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      startDate: startDate ?? this.startDate,
      updatedAt: updatedAt ?? this.updatedAt,
      maxPoints: maxPoints ?? this.maxPoints,
      passingGrade: passingGrade ?? this.passingGrade,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      allowLateSubmissions: allowLateSubmissions ?? this.allowLateSubmissions,
      latePenaltyPercentage: latePenaltyPercentage ?? this.latePenaltyPercentage,
      attachments: attachments ?? this.attachments,
      allowedFileTypes: allowedFileTypes ?? this.allowedFileTypes,
      maxFileSize: maxFileSize ?? this.maxFileSize,
      requiresSubmissionFile: requiresSubmissionFile ?? this.requiresSubmissionFile,
      allowMultipleAttempts: allowMultipleAttempts ?? this.allowMultipleAttempts,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      rubricId: rubricId ?? this.rubricId,
      isPublished: isPublished ?? this.isPublished,
      enablePeerReview: enablePeerReview ?? this.enablePeerReview,
      peerReviewCount: peerReviewCount ?? this.peerReviewCount,
      questions: questions ?? this.questions,
      gradingMethod: gradingMethod ?? this.gradingMethod,
      autoGrade: autoGrade ?? this.autoGrade,
      externalUrl: externalUrl ?? this.externalUrl,
      visibility: visibility ?? this.visibility,
      groupIds: groupIds ?? this.groupIds,
      enableDiscussion: enableDiscussion ?? this.enableDiscussion,
      discussionPrompt: discussionPrompt ?? this.discussionPrompt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        courseId,
        courseName,
        title,
        description,
        instructions,
        type,
        status,
        createdAt,
        dueDate,
        startDate,
        updatedAt,
        maxPoints,
        passingGrade,
        estimatedMinutes,
        allowLateSubmissions,
        latePenaltyPercentage,
        attachments,
        allowedFileTypes,
        maxFileSize,
        requiresSubmissionFile,
        allowMultipleAttempts,
        maxAttempts,
        priority,
        tags,
        rubricId,
        isPublished,
        enablePeerReview,
        peerReviewCount,
        questions,
        gradingMethod,
        autoGrade,
        externalUrl,
        visibility,
        groupIds,
        enableDiscussion,
        discussionPrompt,
      ];

  // Helper methods
  bool get isOverdue {
    return DateTime.now().isAfter(dueDate) && status != AssignmentStatus.completed;
  }

  bool get isDueToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final assignmentDue = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return today == assignmentDue;
  }

  bool get isDueSoon {
    final now = DateTime.now();
    final difference = dueDate.difference(now);
    return difference.inDays <= 7 && difference.inDays > 0;
  }

  Duration get timeUntilDue {
    return dueDate.difference(DateTime.now());
  }

  String get timeUntilDueDisplay {
    final duration = timeUntilDue;
    if (duration.isNegative) {
      final overdue = duration.abs();
      if (overdue.inDays > 0) {
        return 'Overdue by ${overdue.inDays} day${overdue.inDays == 1 ? '' : 's'}';
      } else if (overdue.inHours > 0) {
        return 'Overdue by ${overdue.inHours} hour${overdue.inHours == 1 ? '' : 's'}';
      } else {
        return 'Overdue by ${overdue.inMinutes} minute${overdue.inMinutes == 1 ? '' : 's'}';
      }
    } else {
      if (duration.inDays > 0) {
        return 'Due in ${duration.inDays} day${duration.inDays == 1 ? '' : 's'}';
      } else if (duration.inHours > 0) {
        return 'Due in ${duration.inHours} hour${duration.inHours == 1 ? '' : 's'}';
      } else {
        return 'Due in ${duration.inMinutes} minute${duration.inMinutes == 1 ? '' : 's'}';
      }
    }
  }

  String get statusDisplayName {
    switch (status) {
      case AssignmentStatus.draft:
        return 'Draft';
      case AssignmentStatus.published:
        return 'Published';
      case AssignmentStatus.active:
        return 'Active';
      case AssignmentStatus.completed:
        return 'Completed';
      case AssignmentStatus.grading:
        return 'Grading';
      case AssignmentStatus.graded:
        return 'Graded';
      case AssignmentStatus.archived:
        return 'Archived';
    }
  }

  String get typeDisplayName {
    switch (type) {
      case AssignmentType.essay:
        return 'Essay';
      case AssignmentType.quiz:
        return 'Quiz';
      case AssignmentType.exam:
        return 'Exam';
      case AssignmentType.project:
        return 'Project';
      case AssignmentType.homework:
        return 'Homework';
      case AssignmentType.lab:
        return 'Lab Assignment';
      case AssignmentType.presentation:
        return 'Presentation';
      case AssignmentType.discussion:
        return 'Discussion';
      case AssignmentType.group_work:
        return 'Group Work';
      case AssignmentType.research:
        return 'Research';
      case AssignmentType.coding:
        return 'Coding Assignment';
      case AssignmentType.other:
        return 'Other';
    }
  }

  String get priorityDisplayName {
    switch (priority) {
      case AssignmentPriority.low:
        return 'Low';
      case AssignmentPriority.medium:
        return 'Medium';
      case AssignmentPriority.high:
        return 'High';
      case AssignmentPriority.urgent:
        return 'Urgent';
    }
  }

  String get estimatedTimeDisplay {
    if (estimatedMinutes < 60) {
      return '${estimatedMinutes}min';
    } else {
      final hours = estimatedMinutes ~/ 60;
      final minutes = estimatedMinutes % 60;
      if (minutes == 0) {
        return '${hours}h';
      } else {
        return '${hours}h ${minutes}min';
      }
    }
  }

  String get dueDateDisplay {
    final now = DateTime.now();
    final difference = dueDate.difference(now);

    if (difference.inDays == 0) {
      return 'Today ${_formatTime(dueDate)}';
    } else if (difference.inDays == 1) {
      return 'Tomorrow ${_formatTime(dueDate)}';
    } else if (difference.inDays == -1) {
      return 'Yesterday ${_formatTime(dueDate)}';
    } else {
      return _formatDate(dueDate);
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDate(DateTime dateTime) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dateTime.day} ${months[dateTime.month]} ${dateTime.year}';
  }

  /// Helper method to parse double values that might come as strings from API
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Helper method to parse boolean values that might come as int or bool from API
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }
}

// Assignment Submission Model
class AssignmentSubmission extends Equatable {
  final String id;
  final String assignmentId;
  final String studentId;
  final String? studentName;
  final DateTime submittedAt;
  final DateTime? lastModifiedAt;
  final SubmissionStatus status;
  final String? submissionText;
  final List<String> attachments;
  final double? grade;
  final String? feedback;
  final String? rubricScores; // JSON string
  final bool isLate;
  final int attemptNumber;
  final Duration? timeSpent;
  final Map<String, dynamic> answers; // For quiz/exam type assignments
  final String? plagiarismScore;
  final DateTime? gradedAt;
  final String? gradedBy;

  const AssignmentSubmission({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    this.studentName,
    required this.submittedAt,
    this.lastModifiedAt,
    this.status = SubmissionStatus.submitted,
    this.submissionText,
    this.attachments = const [],
    this.grade,
    this.feedback,
    this.rubricScores,
    this.isLate = false,
    this.attemptNumber = 1,
    this.timeSpent,
    this.answers = const {},
    this.plagiarismScore,
    this.gradedAt,
    this.gradedBy,
  });

  factory AssignmentSubmission.fromMap(Map<String, dynamic> map) {
    return AssignmentSubmission(
      id: map['id'] as String,
      assignmentId: map['assignment_id'] as String,
      studentId: map['student_id'] as String,
      studentName: map['student_name'] as String?,
      submittedAt: DateTime.parse(map['submitted_at'] as String),
      lastModifiedAt: map['last_modified_at'] != null
          ? DateTime.parse(map['last_modified_at'] as String)
          : null,
      status: SubmissionStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String?),
        orElse: () => SubmissionStatus.submitted,
      ),
      submissionText: map['submission_text'] as String?,
      attachments: (map['attachments'] as String?)
              ?.split(',')
              .where((att) => att.isNotEmpty)
              .toList() ??
          [],
      grade: (map['grade'] as num?)?.toDouble(),
      feedback: map['feedback'] as String?,
      rubricScores: map['rubric_scores'] as String?,
      isLate: (map['is_late'] as int?) == 1,
      attemptNumber: (map['attempt_number'] as int?) ?? 1,
      timeSpent: map['time_spent_minutes'] != null
          ? Duration(minutes: map['time_spent_minutes'] as int)
          : null,
      answers: {}, // TODO: Parse answers from JSON
      plagiarismScore: map['plagiarism_score'] as String?,
      gradedAt: map['graded_at'] != null
          ? DateTime.parse(map['graded_at'] as String)
          : null,
      gradedBy: map['graded_by'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'assignment_id': assignmentId,
      'student_id': studentId,
      'student_name': studentName,
      'submitted_at': submittedAt.toIso8601String(),
      'last_modified_at': lastModifiedAt?.toIso8601String(),
      'status': status.name,
      'submission_text': submissionText,
      'attachments': attachments.join(','),
      'grade': grade,
      'feedback': feedback,
      'rubric_scores': rubricScores,
      'is_late': isLate ? 1 : 0,
      'attempt_number': attemptNumber,
      'time_spent_minutes': timeSpent?.inMinutes,
      'answers': '', // TODO: Serialize answers to JSON
      'plagiarism_score': plagiarismScore,
      'graded_at': gradedAt?.toIso8601String(),
      'graded_by': gradedBy,
    };
  }

  @override
  List<Object?> get props => [
        id,
        assignmentId,
        studentId,
        studentName,
        submittedAt,
        lastModifiedAt,
        status,
        submissionText,
        attachments,
        grade,
        feedback,
        rubricScores,
        isLate,
        attemptNumber,
        timeSpent,
        answers,
        plagiarismScore,
        gradedAt,
        gradedBy,
      ];

  String get statusDisplayName {
    switch (status) {
      case SubmissionStatus.draft:
        return 'Draft';
      case SubmissionStatus.submitted:
        return 'Submitted';
      case SubmissionStatus.grading:
        return 'Being Graded';
      case SubmissionStatus.graded:
        return 'Graded';
      case SubmissionStatus.returned:
        return 'Returned';
      case SubmissionStatus.resubmitted:
        return 'Resubmitted';
    }
  }

  String get gradeDisplayName {
    if (grade == null) return 'Not Graded';
    return '${grade!.toStringAsFixed(1)}/100';
  }
}

// Assignment Question Model (for quizzes/exams)
class AssignmentQuestion extends Equatable {
  final String id;
  final String assignmentId;
  final int questionNumber;
  final QuestionType type;
  final String questionText;
  final List<String> options; // For multiple choice
  final String? correctAnswer;
  final List<String>? correctAnswers; // For multiple select
  final double points;
  final String? explanation;
  final String? imageUrl;
  final Map<String, dynamic> metadata;

  const AssignmentQuestion({
    required this.id,
    required this.assignmentId,
    required this.questionNumber,
    required this.type,
    required this.questionText,
    this.options = const [],
    this.correctAnswer,
    this.correctAnswers,
    this.points = 1.0,
    this.explanation,
    this.imageUrl,
    this.metadata = const {},
  });

  @override
  List<Object?> get props => [
        id,
        assignmentId,
        questionNumber,
        type,
        questionText,
        options,
        correctAnswer,
        correctAnswers,
        points,
        explanation,
        imageUrl,
        metadata,
      ];
}

// Enums
enum AssignmentType {
  essay,
  quiz,
  exam,
  project,
  homework,
  lab,
  presentation,
  discussion,
  group_work,
  research,
  coding,
  other,
}

enum AssignmentStatus {
  draft,
  published,
  active,
  completed,
  grading,
  graded,
  archived,
}

enum AssignmentPriority {
  low,
  medium,
  high,
  urgent,
}

enum AssignmentVisibility {
  course,
  group,
  individual,
  public,
}

enum GradingMethod {
  points,
  percentage,
  rubric,
  pass_fail,
  letter_grade,
}

enum SubmissionStatus {
  draft,
  submitted,
  grading,
  graded,
  returned,
  resubmitted,
}

enum QuestionType {
  multiple_choice,
  multiple_select,
  true_false,
  short_answer,
  essay,
  fill_in_blank,
  matching,
  ordering,
}

// Assignment Statistics Model
class AssignmentStatistics extends Equatable {
  final String assignmentId;
  final int totalStudents;
  final int submittedCount;
  final int gradedCount;
  final int lateSubmissions;
  final double averageGrade;
  final double highestGrade;
  final double lowestGrade;
  final Duration averageTimeSpent;
  final Map<String, int> gradeDistribution;
  final DateTime lastUpdated;

  const AssignmentStatistics({
    required this.assignmentId,
    required this.totalStudents,
    required this.submittedCount,
    required this.gradedCount,
    required this.lateSubmissions,
    required this.averageGrade,
    required this.highestGrade,
    required this.lowestGrade,
    required this.averageTimeSpent,
    required this.gradeDistribution,
    required this.lastUpdated,
  });

  @override
  List<Object?> get props => [
        assignmentId,
        totalStudents,
        submittedCount,
        gradedCount,
        lateSubmissions,
        averageGrade,
        highestGrade,
        lowestGrade,
        averageTimeSpent,
        gradeDistribution,
        lastUpdated,
      ];

  double get submissionRate => totalStudents > 0 ? (submittedCount / totalStudents) * 100 : 0;
  double get gradingProgress => submittedCount > 0 ? (gradedCount / submittedCount) * 100 : 0;
  double get lateSubmissionRate => submittedCount > 0 ? (lateSubmissions / submittedCount) * 100 : 0;
}