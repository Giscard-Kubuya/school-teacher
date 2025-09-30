import 'package:equatable/equatable.dart';
import 'teacher.dart';
import 'teacher_profile.dart';

/// Combined model that links Teacher with TeacherProfile
/// This model provides a unified view while avoiding field duplication
class TeacherWithProfile extends Equatable {
  final Teacher teacher;
  final TeacherProfile? profile;

  const TeacherWithProfile({
    required this.teacher,
    this.profile,
  });

  /// Core teacher data (from Teacher table)
  String get id => teacher.id;
  String get username => teacher.username;
  String? get email => teacher.email;
  String get fullName => teacher.fullName;
  String? get bio => teacher.bio;
  String get university => teacher.university;
  String? get department => teacher.department;
  String? get profileImagePath => teacher.profileImagePath;
  bool get isActive => teacher.isActive;
  DateTime get createdAt => teacher.createdAt;
  DateTime get updatedAt => teacher.updatedAt;

  // Sync metadata from teacher (unified ID system - no serverId needed)
  String get syncStatus => teacher.syncStatus;
  DateTime? get lastSyncedAt => teacher.lastSyncedAt;
  int get syncVersion => teacher.syncVersion;
  bool get isDirty => teacher.isDirty;
  String? get conflictData => teacher.conflictData;
  String? get syncHash => teacher.syncHash;

  /// Extended profile data (from TeacherProfile table)
  TeacherTitle? get title => profile?.title;
  String? get firstName => profile?.firstName;
  String? get lastName => profile?.lastName;
  String? get middleName => profile?.middleName;
  String? get preferredName => profile?.preferredName;
  String? get displayName => profile?.displayName;
  DateTime? get dateOfBirth => profile?.dateOfBirth;
  String? get nationality => profile?.nationality;
  String? get languagesSpoken => profile?.languagesSpoken;
  String? get personalStatement => profile?.personalStatement;
  String? get researchInterests => profile?.researchInterests;
  List<String> get teachingSubjects => profile?.teachingSubjects ?? [];
  List<TeacherSpecialization> get specializations => profile?.specializations ?? [];
  TeacherLevel? get teachingLevel => profile?.teachingLevel;
  EmploymentStatus get employmentStatus => profile?.employmentStatus ?? EmploymentStatus.fullTime;
  String? get employeeId => profile?.employeeId;
  DateTime? get hireDate => profile?.hireDate;
  String? get officeLocation => profile?.officeLocation;
  String? get officeHours => profile?.officeHours;
  Contact get contact => profile?.contact ?? const Contact();
  Address? get homeAddress => profile?.homeAddress;
  Address? get workAddress => profile?.workAddress;
  List<Education> get education => profile?.education ?? [];
  List<Experience> get experience => profile?.experience ?? [];
  List<String> get certifications => profile?.certifications ?? [];
  List<String> get awards => profile?.awards ?? [];
  List<String> get publications => profile?.publications ?? [];
  Map<String, dynamic> get settings => profile?.settings ?? {};
  Map<String, dynamic> get preferences => profile?.preferences ?? {};
  bool get isPublic => profile?.isPublic ?? true;
  bool get allowStudentContact => profile?.allowStudentContact ?? true;
  bool get showContactInfo => profile?.showContactInfo ?? true;
  bool get showPersonalInfo => profile?.showPersonalInfo ?? false;

  /// Computed properties that prioritize teacher data over profile data
  String get displayFullName {
    // Prioritize teacher's fullName first, then profile's fullName as fallback
    if (teacher.fullName.isNotEmpty) {
      return teacher.fullName;
    }
    if (profile != null && profile!.hasBasicInfo) {
      return profile!.fullName;
    }
    return teacher.fullName;
  }

  String get formalName {
    // Use profile's formal name if available, otherwise fall back to teacher's fullName
    if (profile != null) {
      return profile!.formalName;
    }
    return teacher.fullName;
  }

  String get initials {
    // Use profile's initials if available, otherwise generate from teacher's fullName
    if (profile != null && profile!.hasBasicInfo) {
      return profile!.initials;
    }

    // Generate initials from teacher's fullName
    final parts = teacher.fullName.split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return teacher.fullName.isNotEmpty ? teacher.fullName[0].toUpperCase() : '';
  }

  String get primaryEmail {
    // Prioritize teacher's email first, then profile's email as fallback
    if (teacher.email?.isNotEmpty == true) {
      return teacher.email!;
    }
    if (profile != null) {
      final profileEmail = profile!.primaryEmail;
      if (profileEmail.isNotEmpty) return profileEmail;
    }
    return '';
  }

  String get primaryPhone => profile?.primaryPhone ?? '';

  String? get bestProfileImageUrl {
    // Prioritize profile's image URL, then fall back to teacher's profile image path
    if (profile?.profileImageUrl?.isNotEmpty == true) {
      return profile!.profileImageUrl;
    }
    return teacher.profileImagePath;
  }

  /// Profile completion and validation
  bool get hasProfile => profile != null;

  bool get hasBasicInfo {
    if (profile != null) {
      return profile!.hasBasicInfo;
    }
    return teacher.fullName.isNotEmpty;
  }

  bool get isProfileComplete {
    if (profile != null) {
      return profile!.isProfileComplete;
    }
    // Basic completion check using teacher data
    return teacher.fullName.isNotEmpty &&
           (teacher.email?.isNotEmpty == true) &&
           teacher.university.isNotEmpty;
  }

  double get completionPercentage {
    if (profile != null) {
      return profile!.completionPercentage;
    }

    // Basic completion calculation using teacher data
    int completed = 0;
    const int total = 6;

    if (teacher.fullName.isNotEmpty) completed++;
    if (teacher.email?.isNotEmpty == true) completed++;
    if (teacher.university.isNotEmpty) completed++;
    if (teacher.department?.isNotEmpty == true) completed++;
    if (teacher.bio?.isNotEmpty == true) completed++;
    if (teacher.profileImagePath?.isNotEmpty == true) completed++;

    return (completed / total) * 100;
  }

  /// Factory constructors
  factory TeacherWithProfile.fromTeacher(Teacher teacher) {
    return TeacherWithProfile(teacher: teacher);
  }

  factory TeacherWithProfile.fromMaps({
    required Map<String, dynamic> teacherMap,
    Map<String, dynamic>? profileMap,
  }) {
    return TeacherWithProfile(
      teacher: Teacher.fromMap(teacherMap),
      profile: profileMap != null ? TeacherProfile.fromMap(profileMap) : null,
    );
  }

  /// Convert to maps for database storage
  Map<String, dynamic> get teacherMap => teacher.toMap();

  Map<String, dynamic>? get profileMap => profile?.toMap();

  /// Convert to API format
  Map<String, dynamic> toApiMap() {
    final data = teacher.toApiMap();

    if (profile != null) {
      // Add non-duplicate profile fields to the API map
      data.addAll({
        'title': profile!.title?.name,
        'first_name': profile!.firstName,
        'last_name': profile!.lastName,
        'middle_name': profile!.middleName,
        'preferred_name': profile!.preferredName,
        'display_name': profile!.displayName,
        'date_of_birth': profile!.dateOfBirth?.toIso8601String(),
        'nationality': profile!.nationality,
        'languages_spoken': profile!.languagesSpoken,
        'personal_statement': profile!.personalStatement,
        'research_interests': profile!.researchInterests,
        'teaching_subjects': profile!.teachingSubjects,
        'specializations': profile!.specializations.map((s) => s.name).toList(),
        'teaching_level': profile!.teachingLevel?.name,
        'employment_status': profile!.employmentStatus.name,
        'employee_id': profile!.employeeId,
        'hire_date': profile!.hireDate?.toIso8601String(),
        'office_location': profile!.officeLocation,
        'office_hours': profile!.officeHours,
        'contact': profile!.contact.toMap(),
        'home_address': profile!.homeAddress?.toMap(),
        'work_address': profile!.workAddress?.toMap(),
        'education': profile!.education.map((e) => e.toMap()).toList(),
        'experience': profile!.experience.map((e) => e.toMap()).toList(),
        'certifications': profile!.certifications,
        'awards': profile!.awards,
        'publications': profile!.publications,
        'settings': profile!.settings,
        'preferences': profile!.preferences,
        'is_public': profile!.isPublic,
        'allow_student_contact': profile!.allowStudentContact,
        'show_contact_info': profile!.showContactInfo,
        'show_personal_info': profile!.showPersonalInfo,
      });
    }

    return data;
  }

  /// Copy methods
  TeacherWithProfile copyWith({
    Teacher? teacher,
    TeacherProfile? profile,
  }) {
    return TeacherWithProfile(
      teacher: teacher ?? this.teacher,
      profile: profile ?? this.profile,
    );
  }

  TeacherWithProfile copyWithUpdatedTeacher({
    String? id,
    String? username,
    String? email,
    String? fullName,
    String? bio,
    String? university,
    String? department,
    String? profileImagePath,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,

    // Sync metadata
    String? syncStatus,
    DateTime? lastSyncedAt,
    int? syncVersion,
    bool? isDirty,
    String? conflictData,
    String? syncHash,
  }) {
    return TeacherWithProfile(
      teacher: teacher.copyWith(
        id: id,
        username: username,
        email: email,
        fullName: fullName,
        bio: bio,
        university: university,
        department: department,
        profileImagePath: profileImagePath,
        isActive: isActive,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
        lastSyncedAt: lastSyncedAt,
        syncVersion: syncVersion,
        isDirty: isDirty,
        conflictData: conflictData,
        syncHash: syncHash,
      ),
      profile: profile,
    );
  }

  TeacherWithProfile copyWithUpdatedProfile(TeacherProfile? updatedProfile) {
    return TeacherWithProfile(
      teacher: teacher,
      profile: updatedProfile,
    );
  }

  @override
  List<Object?> get props => [teacher, profile];

  @override
  String toString() {
    return 'TeacherWithProfile(id: $id, fullName: $displayFullName, hasProfile: $hasProfile, completion: ${completionPercentage.toStringAsFixed(1)}%)';
  }
}