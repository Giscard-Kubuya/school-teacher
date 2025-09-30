import 'package:equatable/equatable.dart';

class Course extends Equatable {
  final String id;
  final String teacherId;
  final String courseCode;
  final String courseName;
  final String department;
  final String semester;
  final String academicYear;
  final int credits;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int maxStudents;
  final int enrolledStudents;
  final CourseStatus status;
  final List<String> prerequisites;
  final List<CourseMeeting> meetings;
  final String? imageUrl;
  final CourseCategory category;
  final CourseLevel level;

  const Course({
    required this.id,
    required this.teacherId,
    required this.courseCode,
    required this.courseName,
    required this.department,
    required this.semester,
    required this.academicYear,
    this.credits = 3,
    this.description,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.maxStudents = 30,
    this.enrolledStudents = 0,
    this.status = CourseStatus.draft,
    this.prerequisites = const [],
    this.meetings = const [],
    this.imageUrl,
    this.category = CourseCategory.core,
    this.level = CourseLevel.undergraduate,
  });

  /// Helper method to parse prerequisites from either String or List format
  static List<String> _parsePrerequisites(dynamic prerequisites) {
    if (prerequisites == null) return [];

    if (prerequisites is String) {
      return prerequisites.split(',').where((p) => p.isNotEmpty).toList();
    } else if (prerequisites is List) {
      return prerequisites.map((p) => p.toString()).toList();
    }

    return [];
  }

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      courseCode: map['course_code'] as String,
      courseName: map['course_name'] as String,
      department: map['department'] as String,
      semester: map['semester'] as String,
      academicYear: map['academic_year'] as String,
      credits: (map['credits'] as int?) ?? 3,
      description: map['description'] as String?,
      isActive: map['is_active'] is bool
          ? (map['is_active'] as bool)
          : (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      maxStudents: (map['max_students'] as int?) ?? 30,
      enrolledStudents: (map['enrolled_students'] as int?) ?? 0,
      status: CourseStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String?),
        orElse: () => CourseStatus.draft,
      ),
      prerequisites: _parsePrerequisites(map['prerequisites']),
      meetings: (map['meetings'] as String?)?.isNotEmpty == true
          ? [] // TODO: Implement proper JSON parsing for meetings
          : [],
      imageUrl: map['image_url'] as String?,
      category: CourseCategory.values.firstWhere(
        (c) => c.name == (map['category'] as String?),
        orElse: () => CourseCategory.core,
      ),
      level: CourseLevel.values.firstWhere(
        (l) => l.name == (map['level'] as String?),
        orElse: () => CourseLevel.undergraduate,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'course_code': courseCode,
      'course_name': courseName,
      'department': department,
      'semester': semester,
      'academic_year': academicYear,
      'credits': credits,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'max_students': maxStudents,
      'enrolled_students': enrolledStudents,
      'status': status.name,
      'prerequisites': prerequisites.join(','),
      'meetings': '', // TODO: Implement proper JSON serialization
      'image_url': imageUrl,
      'category': category.name,
      'level': level.name,
    };
  }

  /// Convert course to map for API requests (preserves array format)
  Map<String, dynamic> toApiMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'course_code': courseCode,
      'course_name': courseName,
      'department': department,
      'semester': semester,
      'academic_year': academicYear,
      'credits': credits,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'max_students': maxStudents,
      'enrolled_students': enrolledStudents,
      'status': status.name,
      'prerequisites': prerequisites, // Keep as array for API
      'meetings': '', // TODO: Implement proper JSON serialization
      'image_url': imageUrl,
      'category': category.name,
      'level': level.name,
    };
  }

  Course copyWith({
    String? id,
    String? teacherId,
    String? courseCode,
    String? courseName,
    String? department,
    String? semester,
    String? academicYear,
    int? credits,
    String? description,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? maxStudents,
    int? enrolledStudents,
    CourseStatus? status,
    List<String>? prerequisites,
    List<CourseMeeting>? meetings,
    String? imageUrl,
    CourseCategory? category,
    CourseLevel? level,
  }) {
    return Course(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      courseCode: courseCode ?? this.courseCode,
      courseName: courseName ?? this.courseName,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      academicYear: academicYear ?? this.academicYear,
      credits: credits ?? this.credits,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      maxStudents: maxStudents ?? this.maxStudents,
      enrolledStudents: enrolledStudents ?? this.enrolledStudents,
      status: status ?? this.status,
      prerequisites: prerequisites ?? this.prerequisites,
      meetings: meetings ?? this.meetings,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      level: level ?? this.level,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        courseCode,
        courseName,
        department,
        semester,
        academicYear,
        credits,
        description,
        isActive,
        createdAt,
        updatedAt,
        maxStudents,
        enrolledStudents,
        status,
        prerequisites,
        meetings,
        imageUrl,
        category,
        level,
      ];

  @override
  String toString() {
    return 'Course(id: $id, courseCode: $courseCode, courseName: $courseName, department: $department)';
  }

  // Helper methods
  double get enrollmentPercentage {
    if (maxStudents == 0) return 0;
    return (enrolledStudents / maxStudents) * 100;
  }

  bool get isFullyEnrolled => enrolledStudents >= maxStudents;

  String get statusDisplayName {
    switch (status) {
      case CourseStatus.draft:
        return 'Draft';
      case CourseStatus.active:
        return 'Active';
      case CourseStatus.completed:
        return 'Completed';
      case CourseStatus.cancelled:
        return 'Cancelled';
      case CourseStatus.archived:
        return 'Archived';
    }
  }

  String get levelDisplayName {
    switch (level) {
      case CourseLevel.undergraduate:
        return 'Undergraduate';
      case CourseLevel.graduate:
        return 'Graduate';
      case CourseLevel.phd:
        return 'PhD';
      case CourseLevel.certificate:
        return 'Certificate';
    }
  }

  String get categoryDisplayName {
    switch (category) {
      case CourseCategory.core:
        return 'Core';
      case CourseCategory.elective:
        return 'Elective';
      case CourseCategory.lab:
        return 'Laboratory';
      case CourseCategory.seminar:
        return 'Seminar';
      case CourseCategory.project:
        return 'Project';
      case CourseCategory.general:
        return 'General';
    }
  }
}

class CourseMeeting extends Equatable {
  final String dayOfWeek;
  final String startTime;
  final String endTime;
  final String location;
  final MeetingType type;

  const CourseMeeting({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.location,
    this.type = MeetingType.lecture,
  });

  Map<String, dynamic> toMap() {
    return {
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'location': location,
      'type': type.name,
    };
  }

  factory CourseMeeting.fromMap(Map<String, dynamic> map) {
    return CourseMeeting(
      dayOfWeek: map['day_of_week'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      location: map['location'] as String,
      type: MeetingType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => MeetingType.lecture,
      ),
    );
  }

  String get typeDisplayName {
    switch (type) {
      case MeetingType.lecture:
        return 'Lecture';
      case MeetingType.lab:
        return 'Lab';
      case MeetingType.tutorial:
        return 'Tutorial';
      case MeetingType.seminar:
        return 'Seminar';
    }
  }

  @override
  List<Object?> get props => [dayOfWeek, startTime, endTime, location, type];
}

enum CourseStatus {
  draft,
  active,
  completed,
  cancelled,
  archived,
}

enum CourseCategory {
  core,
  elective,
  lab,
  seminar,
  project,
  general,
}

enum CourseLevel {
  undergraduate,
  graduate,
  phd,
  certificate,
}

enum MeetingType {
  lecture,
  lab,
  tutorial,
  seminar,
}