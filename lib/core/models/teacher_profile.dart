import 'package:equatable/equatable.dart';

/// IMPORTANT: TeacherProfile model design philosophy
///
/// This model is designed to work with the Teacher model in a complementary way:
/// - Teacher table contains core identity data (id, username, email, fullName, university, department, etc.)
/// - TeacherProfile table contains extended profile data (personal details, education, experience, etc.)
///
/// When displaying data in the UI, use TeacherWithProfile model which:
/// - Prioritizes Teacher table data for core fields (email, fullName, university, department, profileImage)
/// - Uses TeacherProfile data for extended fields (education, experience, personal statement, etc.)
///
/// This avoids data duplication while providing rich profile functionality.

enum TeacherTitle {
  mr,
  mrs,
  ms,
  dr,
  prof,
  assistant,
  associate,
  lecturer,
  instructor
}

enum TeacherSpecialization {
  mathematics,
  physics,
  chemistry,
  biology,
  computerScience,
  engineering,
  literature,
  history,
  geography,
  economics,
  business,
  psychology,
  sociology,
  philosophy,
  arts,
  music,
  physicalEducation,
  languages,
  other
}

enum EmploymentStatus {
  fullTime,
  partTime,
  contract,
  visiting,
  emeritus,
  sabbatical,
  retired
}

enum TeacherLevel {
  primary,
  secondary,
  highSchool,
  undergraduate,
  graduate,
  postgraduate,
  research
}

class Contact extends Equatable {
  final String? primaryPhone;
  final String? secondaryPhone;
  final String? workPhone;
  final String? personalEmail;
  final String? workEmail;
  final String? linkedinProfile;
  final String? academicProfile;
  final String? researchGateProfile;
  final String? orcidId;

  const Contact({
    this.primaryPhone,
    this.secondaryPhone,
    this.workPhone,
    this.personalEmail,
    this.workEmail,
    this.linkedinProfile,
    this.academicProfile,
    this.researchGateProfile,
    this.orcidId,
  });

  factory Contact.fromMap(Map<String, dynamic> map) {
    return Contact(
      primaryPhone: map['primary_phone'] as String?,
      secondaryPhone: map['secondary_phone'] as String?,
      workPhone: map['work_phone'] as String?,
      personalEmail: map['personal_email'] as String?,
      workEmail: map['work_email'] as String?,
      linkedinProfile: map['linkedin_profile'] as String?,
      academicProfile: map['academic_profile'] as String?,
      researchGateProfile: map['research_gate_profile'] as String?,
      orcidId: map['orcid_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'primary_phone': primaryPhone,
      'secondary_phone': secondaryPhone,
      'work_phone': workPhone,
      'personal_email': personalEmail,
      'work_email': workEmail,
      'linkedin_profile': linkedinProfile,
      'academic_profile': academicProfile,
      'research_gate_profile': researchGateProfile,
      'orcid_id': orcidId,
    };
  }

  Contact copyWith({
    String? primaryPhone,
    String? secondaryPhone,
    String? workPhone,
    String? personalEmail,
    String? workEmail,
    String? linkedinProfile,
    String? academicProfile,
    String? researchGateProfile,
    String? orcidId,
  }) {
    return Contact(
      primaryPhone: primaryPhone ?? this.primaryPhone,
      secondaryPhone: secondaryPhone ?? this.secondaryPhone,
      workPhone: workPhone ?? this.workPhone,
      personalEmail: personalEmail ?? this.personalEmail,
      workEmail: workEmail ?? this.workEmail,
      linkedinProfile: linkedinProfile ?? this.linkedinProfile,
      academicProfile: academicProfile ?? this.academicProfile,
      researchGateProfile: researchGateProfile ?? this.researchGateProfile,
      orcidId: orcidId ?? this.orcidId,
    );
  }

  @override
  List<Object?> get props => [
        primaryPhone,
        secondaryPhone,
        workPhone,
        personalEmail,
        workEmail,
        linkedinProfile,
        academicProfile,
        researchGateProfile,
        orcidId,
      ];
}

class Address extends Equatable {
  final String? street;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final bool isWorkAddress;

  const Address({
    this.street,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.isWorkAddress = false,
  });

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      street: map['street'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      postalCode: map['postal_code'] as String?,
      country: map['country'] as String?,
      isWorkAddress: (map['is_work_address'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'street': street,
      'city': city,
      'state': state,
      'postal_code': postalCode,
      'country': country,
      'is_work_address': isWorkAddress ? 1 : 0,
    };
  }

  String get formattedAddress {
    final parts = <String>[];
    if (street?.isNotEmpty == true) parts.add(street!);
    if (city?.isNotEmpty == true) parts.add(city!);
    if (state?.isNotEmpty == true) parts.add(state!);
    if (postalCode?.isNotEmpty == true) parts.add(postalCode!);
    if (country?.isNotEmpty == true) parts.add(country!);
    return parts.join(', ');
  }

  Address copyWith({
    String? street,
    String? city,
    String? state,
    String? postalCode,
    String? country,
    bool? isWorkAddress,
  }) {
    return Address(
      street: street ?? this.street,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      isWorkAddress: isWorkAddress ?? this.isWorkAddress,
    );
  }

  @override
  List<Object?> get props => [
        street,
        city,
        state,
        postalCode,
        country,
        isWorkAddress,
      ];
}

class Education extends Equatable {
  final String id;
  final String institution;
  final String degree;
  final String? fieldOfStudy;
  final DateTime? graduationDate;
  final double? gpa;
  final String? honors;
  final String? thesis;
  final String? supervisor;

  const Education({
    required this.id,
    required this.institution,
    required this.degree,
    this.fieldOfStudy,
    this.graduationDate,
    this.gpa,
    this.honors,
    this.thesis,
    this.supervisor,
  });

  factory Education.fromMap(Map<String, dynamic> map) {
    return Education(
      id: map['id'] as String,
      institution: map['institution'] as String,
      degree: map['degree'] as String,
      fieldOfStudy: map['field_of_study'] as String?,
      graduationDate: map['graduation_date'] != null
          ? DateTime.parse(map['graduation_date'] as String)
          : null,
      gpa: (map['gpa'] as num?)?.toDouble(),
      honors: map['honors'] as String?,
      thesis: map['thesis'] as String?,
      supervisor: map['supervisor'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'institution': institution,
      'degree': degree,
      'field_of_study': fieldOfStudy,
      'graduation_date': graduationDate?.toIso8601String(),
      'gpa': gpa,
      'honors': honors,
      'thesis': thesis,
      'supervisor': supervisor,
    };
  }

  Education copyWith({
    String? id,
    String? institution,
    String? degree,
    String? fieldOfStudy,
    DateTime? graduationDate,
    double? gpa,
    String? honors,
    String? thesis,
    String? supervisor,
  }) {
    return Education(
      id: id ?? this.id,
      institution: institution ?? this.institution,
      degree: degree ?? this.degree,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      graduationDate: graduationDate ?? this.graduationDate,
      gpa: gpa ?? this.gpa,
      honors: honors ?? this.honors,
      thesis: thesis ?? this.thesis,
      supervisor: supervisor ?? this.supervisor,
    );
  }

  @override
  List<Object?> get props => [
        id,
        institution,
        degree,
        fieldOfStudy,
        graduationDate,
        gpa,
        honors,
        thesis,
        supervisor,
      ];
}

class Experience extends Equatable {
  final String id;
  final String position;
  final String institution;
  final String? department;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isCurrent;
  final String? description;
  final List<String> achievements;
  final String? location;

  const Experience({
    required this.id,
    required this.position,
    required this.institution,
    this.department,
    required this.startDate,
    this.endDate,
    this.isCurrent = false,
    this.description,
    this.achievements = const [],
    this.location,
  });

  factory Experience.fromMap(Map<String, dynamic> map) {
    return Experience(
      id: map['id'] as String,
      position: map['position'] as String,
      institution: map['institution'] as String,
      department: map['department'] as String?,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] != null
          ? DateTime.parse(map['end_date'] as String)
          : null,
      isCurrent: (map['is_current'] as int?) == 1,
      description: map['description'] as String?,
      achievements: (map['achievements'] as String?)?.split('|') ?? [],
      location: map['location'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'position': position,
      'institution': institution,
      'department': department,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'is_current': isCurrent ? 1 : 0,
      'description': description,
      'achievements': achievements.join('|'),
      'location': location,
    };
  }

  String get duration {
    final startYear = startDate.year;
    final endYear = isCurrent ? DateTime.now().year : endDate?.year;
    if (endYear == null || startYear == endYear) {
      return startYear.toString();
    }
    return '$startYear - $endYear';
  }

  Experience copyWith({
    String? id,
    String? position,
    String? institution,
    String? department,
    DateTime? startDate,
    DateTime? endDate,
    bool? isCurrent,
    String? description,
    List<String>? achievements,
    String? location,
  }) {
    return Experience(
      id: id ?? this.id,
      position: position ?? this.position,
      institution: institution ?? this.institution,
      department: department ?? this.department,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isCurrent: isCurrent ?? this.isCurrent,
      description: description ?? this.description,
      achievements: achievements ?? this.achievements,
      location: location ?? this.location,
    );
  }

  @override
  List<Object?> get props => [
        id,
        position,
        institution,
        department,
        startDate,
        endDate,
        isCurrent,
        description,
        achievements,
        location,
      ];
}

class TeacherProfile extends Equatable {
  final String teacherId;
  final TeacherTitle? title;
  final String? firstName;
  final String? lastName;
  final String? middleName;
  final String? preferredName;
  final String? displayName;
  final DateTime? dateOfBirth;
  final String? nationality;
  final String? languagesSpoken;
  final String? profileImageUrl;
  final String? personalStatement;
  final String? researchInterests;
  final List<String> teachingSubjects;
  final List<TeacherSpecialization> specializations;
  final TeacherLevel? teachingLevel;
  final EmploymentStatus employmentStatus;
  final String? employeeId;
  final DateTime? hireDate;
  final String? officeLocation;
  final String? officeHours;
  final Contact contact;
  final Address? homeAddress;
  final Address? workAddress;
  final List<Education> education;
  final List<Experience> experience;
  final List<String> certifications;
  final List<String> awards;
  final List<String> publications;
  final Map<String, dynamic> settings;
  final Map<String, dynamic> preferences;
  final bool isPublic;
  final bool allowStudentContact;
  final bool showContactInfo;
  final bool showPersonalInfo;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TeacherProfile({
    required this.teacherId,
    this.title,
    this.firstName,
    this.lastName,
    this.middleName,
    this.preferredName,
    this.displayName,
    this.dateOfBirth,
    this.nationality,
    this.languagesSpoken,
    this.profileImageUrl,
    this.personalStatement,
    this.researchInterests,
    this.teachingSubjects = const [],
    this.specializations = const [],
    this.teachingLevel,
    this.employmentStatus = EmploymentStatus.fullTime,
    this.employeeId,
    this.hireDate,
    this.officeLocation,
    this.officeHours,
    this.contact = const Contact(),
    this.homeAddress,
    this.workAddress,
    this.education = const [],
    this.experience = const [],
    this.certifications = const [],
    this.awards = const [],
    this.publications = const [],
    this.settings = const {},
    this.preferences = const {},
    this.isPublic = true,
    this.allowStudentContact = true,
    this.showContactInfo = true,
    this.showPersonalInfo = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// IMPORTANT: For fullName, use Teacher.fullName instead of this method
  /// This method is kept for internal profile purposes but TeacherWithProfile
  /// should prioritize Teacher.fullName over this constructed name
  String get fullName {
    final parts = <String>[];
    if (firstName?.isNotEmpty == true) parts.add(firstName!);
    if (middleName?.isNotEmpty == true) parts.add(middleName!);
    if (lastName?.isNotEmpty == true) parts.add(lastName!);
    return parts.join(' ');
  }

  String get formalName {
    final parts = <String>[];
    if (title != null) {
      parts.add(_getTitleString(title!));
    }
    if (firstName?.isNotEmpty == true) parts.add(firstName!);
    if (lastName?.isNotEmpty == true) parts.add(lastName!);
    return parts.join(' ');
  }

  String get initials {
    final parts = <String>[];
    if (firstName?.isNotEmpty == true) parts.add(firstName![0].toUpperCase());
    if (lastName?.isNotEmpty == true) parts.add(lastName![0].toUpperCase());
    return parts.join('');
  }

  /// IMPORTANT: For email, use Teacher.email instead of this method
  /// This method is kept for backward compatibility but TeacherWithProfile
  /// should prioritize Teacher.email over profile contact emails
  String get primaryEmail => contact.workEmail ?? contact.personalEmail ?? '';

  String get primaryPhone => contact.workPhone ?? contact.primaryPhone ?? '';

  bool get hasBasicInfo =>
      firstName?.isNotEmpty == true && lastName?.isNotEmpty == true;

  /// IMPORTANT: For profile completion checks, use TeacherWithProfile.isProfileComplete
  /// This method only checks TeacherProfile fields and doesn't consider Teacher data
  bool get isProfileComplete {
    return hasBasicInfo &&
        primaryEmail.isNotEmpty &&
        teachingSubjects.isNotEmpty &&
        specializations.isNotEmpty;
  }

  /// IMPORTANT: For completion percentage, use TeacherWithProfile.completionPercentage
  /// This method only calculates based on TeacherProfile fields and doesn't consider Teacher data
  double get completionPercentage {
    int completed = 0;
    const int total = 10;

    if (hasBasicInfo) completed++;
    if (primaryEmail.isNotEmpty) completed++;
    if (primaryPhone.isNotEmpty) completed++;
    if (teachingSubjects.isNotEmpty) completed++;
    if (specializations.isNotEmpty) completed++;
    if (personalStatement?.isNotEmpty == true) completed++;
    if (education.isNotEmpty) completed++;
    if (experience.isNotEmpty) completed++;
    if (profileImageUrl?.isNotEmpty == true) completed++;
    if (officeLocation?.isNotEmpty == true) completed++;

    return (completed / total) * 100;
  }

  static String _getTitleString(TeacherTitle title) {
    switch (title) {
      case TeacherTitle.mr:
        return 'Mr.';
      case TeacherTitle.mrs:
        return 'Mrs.';
      case TeacherTitle.ms:
        return 'Ms.';
      case TeacherTitle.dr:
        return 'Dr.';
      case TeacherTitle.prof:
        return 'Prof.';
      case TeacherTitle.assistant:
        return 'Asst. Prof.';
      case TeacherTitle.associate:
        return 'Assoc. Prof.';
      case TeacherTitle.lecturer:
        return 'Lecturer';
      case TeacherTitle.instructor:
        return 'Instructor';
    }
  }

  factory TeacherProfile.fromMap(Map<String, dynamic> map) {
    return TeacherProfile(
      teacherId: map['teacher_id'] as String,
      title: map['title'] != null
          ? TeacherTitle.values.firstWhere(
              (t) => t.name == map['title'],
              orElse: () => TeacherTitle.mr,
            )
          : null,
      firstName: map['first_name'] as String?,
      lastName: map['last_name'] as String?,
      middleName: map['middle_name'] as String?,
      preferredName: map['preferred_name'] as String?,
      displayName: map['display_name'] as String?,
      dateOfBirth: map['date_of_birth'] != null
          ? DateTime.parse(map['date_of_birth'] as String)
          : null,
      nationality: map['nationality'] as String?,
      languagesSpoken: map['languages_spoken'] as String?,
      profileImageUrl: map['profile_image_url'] as String?,
      personalStatement: map['personal_statement'] as String?,
      researchInterests: map['research_interests'] as String?,
      teachingSubjects: (map['teaching_subjects'] as String?)?.split('|') ?? [],
      specializations: (map['specializations'] as String?)
              ?.split('|')
              .map((s) => TeacherSpecialization.values.firstWhere(
                    (spec) => spec.name == s,
                    orElse: () => TeacherSpecialization.other,
                  ))
              .toList() ??
          [],
      teachingLevel: map['teaching_level'] != null
          ? TeacherLevel.values.firstWhere(
              (l) => l.name == map['teaching_level'],
              orElse: () => TeacherLevel.undergraduate,
            )
          : null,
      employmentStatus: EmploymentStatus.values.firstWhere(
        (s) => s.name == (map['employment_status'] ?? 'fullTime'),
        orElse: () => EmploymentStatus.fullTime,
      ),
      employeeId: map['employee_id'] as String?,
      hireDate: map['hire_date'] != null
          ? DateTime.parse(map['hire_date'] as String)
          : null,
      officeLocation: map['office_location'] as String?,
      officeHours: map['office_hours'] as String?,
      contact: Contact.fromMap(Map<String, dynamic>.from(map['contact'] ?? {})),
      homeAddress: map['home_address'] != null
          ? Address.fromMap(Map<String, dynamic>.from(map['home_address']))
          : null,
      workAddress: map['work_address'] != null
          ? Address.fromMap(Map<String, dynamic>.from(map['work_address']))
          : null,
      education: (map['education'] as List<dynamic>?)
              ?.map((e) => Education.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      experience: (map['experience'] as List<dynamic>?)
              ?.map((e) => Experience.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      certifications: (map['certifications'] as String?)?.split('|') ?? [],
      awards: (map['awards'] as String?)?.split('|') ?? [],
      publications: (map['publications'] as String?)?.split('|') ?? [],
      settings: Map<String, dynamic>.from(map['settings'] ?? {}),
      preferences: Map<String, dynamic>.from(map['preferences'] ?? {}),
      isPublic: (map['is_public'] as int?) == 1,
      allowStudentContact: (map['allow_student_contact'] as int?) == 1,
      showContactInfo: (map['show_contact_info'] as int?) == 1,
      showPersonalInfo: (map['show_personal_info'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teacher_id': teacherId,
      'title': title?.name,
      'first_name': firstName,
      'last_name': lastName,
      'middle_name': middleName,
      'preferred_name': preferredName,
      'display_name': displayName,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'nationality': nationality,
      'languages_spoken': languagesSpoken,
      'profile_image_url': profileImageUrl,
      'personal_statement': personalStatement,
      'research_interests': researchInterests,
      'teaching_subjects': teachingSubjects.join('|'),
      'specializations': specializations.map((s) => s.name).join('|'),
      'teaching_level': teachingLevel?.name,
      'employment_status': employmentStatus.name,
      'employee_id': employeeId,
      'hire_date': hireDate?.toIso8601String(),
      'office_location': officeLocation,
      'office_hours': officeHours,
      'contact': contact.toMap(),
      'home_address': homeAddress?.toMap(),
      'work_address': workAddress?.toMap(),
      'education': education.map((e) => e.toMap()).toList(),
      'experience': experience.map((e) => e.toMap()).toList(),
      'certifications': certifications.join('|'),
      'awards': awards.join('|'),
      'publications': publications.join('|'),
      'settings': settings,
      'preferences': preferences,
      'is_public': isPublic ? 1 : 0,
      'allow_student_contact': allowStudentContact ? 1 : 0,
      'show_contact_info': showContactInfo ? 1 : 0,
      'show_personal_info': showPersonalInfo ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  TeacherProfile copyWith({
    String? teacherId,
    TeacherTitle? title,
    String? firstName,
    String? lastName,
    String? middleName,
    String? preferredName,
    String? displayName,
    DateTime? dateOfBirth,
    String? nationality,
    String? languagesSpoken,
    String? profileImageUrl,
    String? personalStatement,
    String? researchInterests,
    List<String>? teachingSubjects,
    List<TeacherSpecialization>? specializations,
    TeacherLevel? teachingLevel,
    EmploymentStatus? employmentStatus,
    String? employeeId,
    DateTime? hireDate,
    String? officeLocation,
    String? officeHours,
    Contact? contact,
    Address? homeAddress,
    Address? workAddress,
    List<Education>? education,
    List<Experience>? experience,
    List<String>? certifications,
    List<String>? awards,
    List<String>? publications,
    Map<String, dynamic>? settings,
    Map<String, dynamic>? preferences,
    bool? isPublic,
    bool? allowStudentContact,
    bool? showContactInfo,
    bool? showPersonalInfo,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TeacherProfile(
      teacherId: teacherId ?? this.teacherId,
      title: title ?? this.title,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      middleName: middleName ?? this.middleName,
      preferredName: preferredName ?? this.preferredName,
      displayName: displayName ?? this.displayName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      nationality: nationality ?? this.nationality,
      languagesSpoken: languagesSpoken ?? this.languagesSpoken,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      personalStatement: personalStatement ?? this.personalStatement,
      researchInterests: researchInterests ?? this.researchInterests,
      teachingSubjects: teachingSubjects ?? this.teachingSubjects,
      specializations: specializations ?? this.specializations,
      teachingLevel: teachingLevel ?? this.teachingLevel,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      employeeId: employeeId ?? this.employeeId,
      hireDate: hireDate ?? this.hireDate,
      officeLocation: officeLocation ?? this.officeLocation,
      officeHours: officeHours ?? this.officeHours,
      contact: contact ?? this.contact,
      homeAddress: homeAddress ?? this.homeAddress,
      workAddress: workAddress ?? this.workAddress,
      education: education ?? this.education,
      experience: experience ?? this.experience,
      certifications: certifications ?? this.certifications,
      awards: awards ?? this.awards,
      publications: publications ?? this.publications,
      settings: settings ?? this.settings,
      preferences: preferences ?? this.preferences,
      isPublic: isPublic ?? this.isPublic,
      allowStudentContact: allowStudentContact ?? this.allowStudentContact,
      showContactInfo: showContactInfo ?? this.showContactInfo,
      showPersonalInfo: showPersonalInfo ?? this.showPersonalInfo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        teacherId,
        title,
        firstName,
        lastName,
        middleName,
        preferredName,
        displayName,
        dateOfBirth,
        nationality,
        languagesSpoken,
        profileImageUrl,
        personalStatement,
        researchInterests,
        teachingSubjects,
        specializations,
        teachingLevel,
        employmentStatus,
        employeeId,
        hireDate,
        officeLocation,
        officeHours,
        contact,
        homeAddress,
        workAddress,
        education,
        experience,
        certifications,
        awards,
        publications,
        settings,
        preferences,
        isPublic,
        allowStudentContact,
        showContactInfo,
        showPersonalInfo,
        createdAt,
        updatedAt,
      ];

  @override
  String toString() {
    return 'TeacherProfile(teacherId: $teacherId, fullName: $fullName, employmentStatus: $employmentStatus)';
  }
}