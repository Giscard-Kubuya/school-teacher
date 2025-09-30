import 'package:equatable/equatable.dart';

class Student extends Equatable {
  final String id;
  final String studentId; // University student ID
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? profileImageUrl;

  // Academic Information
  final String facultyId;
  final String facultyName;
  final String departmentId;
  final String departmentName;
  final String? program; // Degree program
  final AcademicLevel level; // Undergraduate, Graduate, PhD, etc.
  final int yearOfStudy;
  final double? gpa;
  final AcademicStatus academicStatus;

  // Personal Information
  final DateTime? dateOfBirth;
  final Gender? gender;
  final String? nationality;
  final String? address;
  final String? emergencyContact;
  final String? emergencyPhone;

  // System Information
  final DateTime enrollmentDate; // When they first enrolled at the university
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const Student({
    required this.id,
    required this.studentId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.profileImageUrl,
    required this.facultyId,
    required this.facultyName,
    required this.departmentId,
    required this.departmentName,
    this.program,
    required this.level,
    required this.yearOfStudy,
    this.gpa,
    this.academicStatus = AcademicStatus.active,
    this.dateOfBirth,
    this.gender,
    this.nationality,
    this.address,
    this.emergencyContact,
    this.emergencyPhone,
    required this.enrollmentDate,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] as String,
      studentId: map['student_id'] as String,
      firstName: map['first_name'] as String,
      lastName: map['last_name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String?,
      profileImageUrl: map['profile_image_url'] as String?,
      facultyId: map['faculty_id'] as String,
      facultyName: map['faculty_name'] as String,
      departmentId: map['department_id'] as String,
      departmentName: map['department_name'] as String,
      program: map['program'] as String?,
      level: AcademicLevel.values.firstWhere(
        (l) => l.name == (map['level'] as String),
        orElse: () => AcademicLevel.undergraduate,
      ),
      yearOfStudy: (map['year_of_study'] as int?) ?? 1,
      gpa: map['gpa'] as double?,
      academicStatus: AcademicStatus.values.firstWhere(
        (s) => s.name == (map['academic_status'] as String?),
        orElse: () => AcademicStatus.active,
      ),
      dateOfBirth: map['date_of_birth'] != null
          ? DateTime.parse(map['date_of_birth'] as String)
          : null,
      gender: map['gender'] != null
          ? Gender.values.firstWhere(
              (g) => g.name == (map['gender'] as String),
              orElse: () => Gender.other,
            )
          : null,
      nationality: map['nationality'] as String?,
      address: map['address'] as String?,
      emergencyContact: map['emergency_contact'] as String?,
      emergencyPhone: map['emergency_phone'] as String?,
      enrollmentDate: DateTime.parse(map['enrollment_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isActive: (map['is_active'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'student_id': studentId,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'profile_image_url': profileImageUrl,
      'faculty_id': facultyId,
      'faculty_name': facultyName,
      'department_id': departmentId,
      'department_name': departmentName,
      'program': program,
      'level': level.name,
      'year_of_study': yearOfStudy,
      'gpa': gpa,
      'academic_status': academicStatus.name,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'gender': gender?.name,
      'nationality': nationality,
      'address': address,
      'emergency_contact': emergencyContact,
      'emergency_phone': emergencyPhone,
      'enrollment_date': enrollmentDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  Student copyWith({
    String? id,
    String? studentId,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? profileImageUrl,
    String? facultyId,
    String? facultyName,
    String? departmentId,
    String? departmentName,
    String? program,
    AcademicLevel? level,
    int? yearOfStudy,
    double? gpa,
    AcademicStatus? academicStatus,
    DateTime? dateOfBirth,
    Gender? gender,
    String? nationality,
    String? address,
    String? emergencyContact,
    String? emergencyPhone,
    DateTime? enrollmentDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return Student(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      facultyId: facultyId ?? this.facultyId,
      facultyName: facultyName ?? this.facultyName,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
      program: program ?? this.program,
      level: level ?? this.level,
      yearOfStudy: yearOfStudy ?? this.yearOfStudy,
      gpa: gpa ?? this.gpa,
      academicStatus: academicStatus ?? this.academicStatus,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      nationality: nationality ?? this.nationality,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      enrollmentDate: enrollmentDate ?? this.enrollmentDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studentId,
        firstName,
        lastName,
        email,
        phone,
        profileImageUrl,
        facultyId,
        facultyName,
        departmentId,
        departmentName,
        program,
        level,
        yearOfStudy,
        gpa,
        academicStatus,
        dateOfBirth,
        gender,
        nationality,
        address,
        emergencyContact,
        emergencyPhone,
        enrollmentDate,
        createdAt,
        updatedAt,
        isActive,
      ];

  // Helper getters
  String get fullName => '$firstName $lastName';
  String get displayName => '$firstName $lastName ($studentId)';
  String get academicInfo => '${level.displayName} - Year $yearOfStudy';
  String get departmentInfo => '$departmentName, $facultyName';

  int get age {
    if (dateOfBirth == null) return 0;
    final now = DateTime.now();
    int age = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      age--;
    }
    return age;
  }

  String get gpaDisplay => gpa != null ? gpa!.toStringAsFixed(2) : 'N/A';
}

class CourseEnrollment extends Equatable {
  final String id;
  final String courseId;
  final String courseName;
  final String courseCode;
  final String studentId;
  final String teacherId;
  final DateTime enrolledAt;
  final EnrollmentStatus status;
  final double? finalGrade;
  final String? gradeNote;
  final DateTime? completedAt;
  final int attendanceCount;
  final int totalSessions;

  const CourseEnrollment({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.studentId,
    required this.teacherId,
    required this.enrolledAt,
    this.status = EnrollmentStatus.active,
    this.finalGrade,
    this.gradeNote,
    this.completedAt,
    this.attendanceCount = 0,
    this.totalSessions = 0,
  });

  factory CourseEnrollment.fromMap(Map<String, dynamic> map) {
    return CourseEnrollment(
      id: map['id'] as String,
      courseId: map['course_id'] as String,
      courseName: map['course_name'] as String,
      courseCode: map['course_code'] as String,
      studentId: map['student_id'] as String,
      teacherId: map['teacher_id'] as String,
      enrolledAt: DateTime.parse(map['enrolled_at'] as String),
      status: EnrollmentStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String),
        orElse: () => EnrollmentStatus.active,
      ),
      finalGrade: map['final_grade'] as double?,
      gradeNote: map['grade_note'] as String?,
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      attendanceCount: (map['attendance_count'] as int?) ?? 0,
      totalSessions: (map['total_sessions'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'course_id': courseId,
      'course_name': courseName,
      'course_code': courseCode,
      'student_id': studentId,
      'teacher_id': teacherId,
      'enrolled_at': enrolledAt.toIso8601String(),
      'status': status.name,
      'final_grade': finalGrade,
      'grade_note': gradeNote,
      'completed_at': completedAt?.toIso8601String(),
      'attendance_count': attendanceCount,
      'total_sessions': totalSessions,
    };
  }

  @override
  List<Object?> get props => [
        id,
        courseId,
        courseName,
        courseCode,
        studentId,
        teacherId,
        enrolledAt,
        status,
        finalGrade,
        gradeNote,
        completedAt,
        attendanceCount,
        totalSessions,
      ];

  // Helper getters
  String get gradeDisplay =>
      finalGrade != null ? finalGrade!.toStringAsFixed(1) : 'N/A';
  double get attendancePercentage {
    if (totalSessions == 0) return 0.0;
    return (attendanceCount / totalSessions) * 100;
  }

  String get attendanceDisplay =>
      '$attendanceCount/$totalSessions (${attendancePercentage.toStringAsFixed(1)}%)';
}

class Faculty extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? dean;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const Faculty({
    required this.id,
    required this.name,
    this.description,
    this.dean,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  factory Faculty.fromMap(Map<String, dynamic> map) {
    return Faculty(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      dean: map['dean'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isActive: (map['is_active'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'dean': dean,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  @override
  List<Object?> get props =>
      [id, name, description, dean, createdAt, updatedAt, isActive];
}

class Department extends Equatable {
  final String id;
  final String facultyId;
  final String name;
  final String? description;
  final String? head;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const Department({
    required this.id,
    required this.facultyId,
    required this.name,
    this.description,
    this.head,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  factory Department.fromMap(Map<String, dynamic> map) {
    return Department(
      id: map['id'] as String,
      facultyId: map['faculty_id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      head: map['head'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isActive: (map['is_active'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'faculty_id': facultyId,
      'name': name,
      'description': description,
      'head': head,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  @override
  List<Object?> get props =>
      [id, facultyId, name, description, head, createdAt, updatedAt, isActive];
}

// Enums
enum AcademicLevel {
  undergraduate,
  graduate,
  masters,
  phd,
  postdoc,
  certificate,
}

extension AcademicLevelExtension on AcademicLevel {
  String get displayName {
    switch (this) {
      case AcademicLevel.undergraduate:
        return 'Undergraduate';
      case AcademicLevel.graduate:
        return 'Graduate';
      case AcademicLevel.masters:
        return 'Masters';
      case AcademicLevel.phd:
        return 'PhD';
      case AcademicLevel.postdoc:
        return 'Post-Doc';
      case AcademicLevel.certificate:
        return 'Certificate';
    }
  }
}

enum AcademicStatus {
  active,
  inactive,
  graduated,
  dropped,
  suspended,
  transfer,
}

extension AcademicStatusExtension on AcademicStatus {
  String get displayName {
    switch (this) {
      case AcademicStatus.active:
        return 'Active';
      case AcademicStatus.inactive:
        return 'Inactive';
      case AcademicStatus.graduated:
        return 'Graduated';
      case AcademicStatus.dropped:
        return 'Dropped';
      case AcademicStatus.suspended:
        return 'Suspended';
      case AcademicStatus.transfer:
        return 'Transfer';
    }
  }
}

enum EnrollmentStatus {
  active,
  completed,
  dropped,
  failed,
  withdrawn,
}

extension EnrollmentStatusExtension on EnrollmentStatus {
  String get displayName {
    switch (this) {
      case EnrollmentStatus.active:
        return 'Active';
      case EnrollmentStatus.completed:
        return 'Completed';
      case EnrollmentStatus.dropped:
        return 'Dropped';
      case EnrollmentStatus.failed:
        return 'Failed';
      case EnrollmentStatus.withdrawn:
        return 'Withdrawn';
    }
  }
}

enum Gender {
  male,
  female,
  other,
}

extension GenderExtension on Gender {
  String get displayName {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.other:
        return 'Other';
    }
  }
}
