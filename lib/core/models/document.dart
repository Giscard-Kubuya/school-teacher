import 'package:equatable/equatable.dart';

class Document extends Equatable {
  final String id;
  final String teacherId;
  final String? courseId; // Optional - can be standalone
  final String? folderId; // Optional - can be in root
  final String title;
  final String? description;
  final DocumentType type;
  final DocumentCategory category;
  final String filePath; // Local file path or content for created docs
  final String? originalFileName;
  final int fileSize; // in bytes
  final String mimeType;
  final bool isCreatedInApp; // true if created in-app, false if uploaded

  // Access Control
  final AccessLevel accessLevel;
  final List<DocumentPermission> permissions;
  final double? paymentAmount; // null if free
  final String? paymentCurrency;

  // Publication
  final PublicationStatus publicationStatus;
  final DateTime? publishedAt;

  // Requirements for access (especially for exams)
  final List<String> requiredCourseIds;
  final List<String> requiredDocumentIds;
  final double? minimumGrade;
  final List<String> allowedStudentIds; // empty = all students

  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;
  final int downloadCount;
  final int viewCount;
  final Map<String, dynamic>? metadata; // For questionnaire data, etc.

  // Questionnaire specific
  final List<QuestionnaireQuestion>? questions;
  final bool? allowStudentSubmissions;
  final DateTime? submissionDeadline;

  const Document({
    required this.id,
    required this.teacherId,
    this.courseId,
    this.folderId,
    required this.title,
    this.description,
    required this.type,
    required this.category,
    required this.filePath,
    this.originalFileName,
    required this.fileSize,
    required this.mimeType,
    required this.isCreatedInApp,
    required this.accessLevel,
    this.permissions = const [],
    this.paymentAmount,
    this.paymentCurrency,
    required this.publicationStatus,
    this.publishedAt,
    this.requiredCourseIds = const [],
    this.requiredDocumentIds = const [],
    this.minimumGrade,
    this.allowedStudentIds = const [],
    required this.createdAt,
    required this.updatedAt,
    this.downloadCount = 0,
    this.viewCount = 0,
    this.metadata,
    this.questions,
    this.allowStudentSubmissions,
    this.submissionDeadline,
  });

  factory Document.fromMap(Map<String, dynamic> map) {
    return Document(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      courseId: map['course_id'] as String?,
      folderId: map['folder_id'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      type: DocumentType.values.firstWhere(
        (t) => t.name == (map['type'] as String),
        orElse: () => DocumentType.general,
      ),
      category: DocumentCategory.values.firstWhere(
        (c) => c.name == (map['category'] as String),
        orElse: () => DocumentCategory.syllabus,
      ),
      filePath: map['file_path'] as String,
      originalFileName: map['original_file_name'] as String?,
      fileSize: (map['file_size'] as int?) ?? 0,
      mimeType: map['mime_type'] as String,
      isCreatedInApp: (map['is_created_in_app'] as int?) == 1,
      accessLevel: AccessLevel.values.firstWhere(
        (a) => a.name == (map['access_level'] as String),
        orElse: () => AccessLevel.public,
      ),
      permissions: _parsePermissions(map['permissions'] as String?),
      paymentAmount: map['payment_amount'] as double?,
      paymentCurrency: map['payment_currency'] as String?,
      publicationStatus: PublicationStatus.values.firstWhere(
        (p) => p.name == (map['publication_status'] as String),
        orElse: () => PublicationStatus.draft,
      ),
      publishedAt: map['published_at'] != null
          ? DateTime.parse(map['published_at'] as String)
          : null,
      requiredCourseIds: _parseStringList(map['required_course_ids'] as String?),
      requiredDocumentIds: _parseStringList(map['required_document_ids'] as String?),
      minimumGrade: map['minimum_grade'] as double?,
      allowedStudentIds: _parseStringList(map['allowed_student_ids'] as String?),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      downloadCount: (map['download_count'] as int?) ?? 0,
      viewCount: (map['view_count'] as int?) ?? 0,
      metadata: map['metadata'] != null
          ? _parseMetadata(map['metadata'] as String)
          : null,
      questions: _parseQuestions(map['questions'] as String?),
      allowStudentSubmissions: map['allow_student_submissions'] != null
          ? (map['allow_student_submissions'] as int) == 1
          : null,
      submissionDeadline: map['submission_deadline'] != null
          ? DateTime.parse(map['submission_deadline'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'course_id': courseId,
      'folder_id': folderId,
      'title': title,
      'description': description,
      'type': type.name,
      'category': category.name,
      'file_path': filePath,
      'original_file_name': originalFileName,
      'file_size': fileSize,
      'mime_type': mimeType,
      'is_created_in_app': isCreatedInApp ? 1 : 0,
      'access_level': accessLevel.name,
      'permissions': _serializePermissions(permissions),
      'payment_amount': paymentAmount,
      'payment_currency': paymentCurrency,
      'publication_status': publicationStatus.name,
      'published_at': publishedAt?.toIso8601String(),
      'required_course_ids': requiredCourseIds.join(','),
      'required_document_ids': requiredDocumentIds.join(','),
      'minimum_grade': minimumGrade,
      'allowed_student_ids': allowedStudentIds.join(','),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'download_count': downloadCount,
      'view_count': viewCount,
      'metadata': metadata != null ? _serializeMetadata(metadata!) : null,
      'questions': questions != null ? _serializeQuestions(questions!) : null,
      'allow_student_submissions': allowStudentSubmissions != null
          ? (allowStudentSubmissions! ? 1 : 0)
          : null,
      'submission_deadline': submissionDeadline?.toIso8601String(),
    };
  }

  /// Convert to API format for server communication
  Map<String, dynamic> toApiMap({Map<String, dynamic>? syncMetadata}) {
    final apiMap = {
      'id': id,
      'teacher_id': teacherId,
      'course_id': courseId,
      'folder_id': folderId,
      'title': title,
      'description': description,
      'type': type.name,
      'category': category.name,
      'file_path': filePath,
      'original_file_name': originalFileName,
      'file_size': fileSize,
      'mime_type': mimeType,
      'is_created_in_app': isCreatedInApp,
      'access_level': accessLevel.name,
      'permissions': permissions.map((p) => p.name).toList(),
      'payment_amount': paymentAmount,
      'payment_currency': paymentCurrency,
      'publication_status': publicationStatus.name,
      'published_at': publishedAt?.toIso8601String(),
      'required_course_ids': requiredCourseIds,
      'required_document_ids': requiredDocumentIds,
      'minimum_grade': minimumGrade,
      'allowed_student_ids': allowedStudentIds,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'download_count': downloadCount,
      'view_count': viewCount,
      'metadata': metadata,
      'questions': questions?.map((q) => {
        'id': q.id,
        'order': q.order,
        'type': q.type.name,
        'question': q.question,
        'options': q.options,
        'required': q.required,
        'correct_answer': q.correctAnswer,
        'points': q.points,
      }).toList(),
      'allow_student_submissions': allowStudentSubmissions,
      'submission_deadline': submissionDeadline?.toIso8601String(),
    };

    // Add sync metadata if provided (required for server sync operations)
    if (syncMetadata != null) {
      apiMap.addAll({
        'sync_status': syncMetadata['sync_status'],
        'sync_version': syncMetadata['sync_version'],
        'last_synced_at': syncMetadata['last_synced_at'],
        'is_dirty': syncMetadata['is_dirty'],
        'conflict_data': syncMetadata['conflict_data'],
        'sync_hash': syncMetadata['sync_hash'],
      });
    }

    return apiMap;
  }

  Document copyWith({
    String? id,
    String? teacherId,
    String? courseId,
    String? folderId,
    String? title,
    String? description,
    DocumentType? type,
    DocumentCategory? category,
    String? filePath,
    String? originalFileName,
    int? fileSize,
    String? mimeType,
    bool? isCreatedInApp,
    AccessLevel? accessLevel,
    List<DocumentPermission>? permissions,
    double? paymentAmount,
    String? paymentCurrency,
    PublicationStatus? publicationStatus,
    DateTime? publishedAt,
    List<String>? requiredCourseIds,
    List<String>? requiredDocumentIds,
    double? minimumGrade,
    List<String>? allowedStudentIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? downloadCount,
    int? viewCount,
    Map<String, dynamic>? metadata,
    List<QuestionnaireQuestion>? questions,
    bool? allowStudentSubmissions,
    DateTime? submissionDeadline,
  }) {
    return Document(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      courseId: courseId ?? this.courseId,
      folderId: folderId ?? this.folderId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      filePath: filePath ?? this.filePath,
      originalFileName: originalFileName ?? this.originalFileName,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      isCreatedInApp: isCreatedInApp ?? this.isCreatedInApp,
      accessLevel: accessLevel ?? this.accessLevel,
      permissions: permissions ?? this.permissions,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      paymentCurrency: paymentCurrency ?? this.paymentCurrency,
      publicationStatus: publicationStatus ?? this.publicationStatus,
      publishedAt: publishedAt ?? this.publishedAt,
      requiredCourseIds: requiredCourseIds ?? this.requiredCourseIds,
      requiredDocumentIds: requiredDocumentIds ?? this.requiredDocumentIds,
      minimumGrade: minimumGrade ?? this.minimumGrade,
      allowedStudentIds: allowedStudentIds ?? this.allowedStudentIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      downloadCount: downloadCount ?? this.downloadCount,
      viewCount: viewCount ?? this.viewCount,
      metadata: metadata ?? this.metadata,
      questions: questions ?? this.questions,
      allowStudentSubmissions: allowStudentSubmissions ?? this.allowStudentSubmissions,
      submissionDeadline: submissionDeadline ?? this.submissionDeadline,
    );
  }

  // Helper methods
  bool get isPublished => publicationStatus == PublicationStatus.published;
  bool get hasPayment => paymentAmount != null && paymentAmount! > 0;
  bool get hasRestrictions => requiredCourseIds.isNotEmpty ||
                             requiredDocumentIds.isNotEmpty ||
                             minimumGrade != null ||
                             allowedStudentIds.isNotEmpty;
  bool get isQuestionnaire => type == DocumentType.questionnaire;
  bool get isExam => type == DocumentType.exam;
  String get displayName => originalFileName ?? title;

  String get accessLevelDisplayName {
    switch (accessLevel) {
      case AccessLevel.public:
        return 'Public';
      case AccessLevel.restricted:
        return 'Restricted';
      case AccessLevel.private:
        return 'Private';
      case AccessLevel.premium:
        return 'Premium';
    }
  }

  String get categoryDisplayName {
    switch (category) {
      case DocumentCategory.syllabus:
        return 'Syllabus';
      case DocumentCategory.lecture:
        return 'Lecture Notes';
      case DocumentCategory.assignment:
        return 'Assignment';
      case DocumentCategory.exam:
        return 'Exam';
      case DocumentCategory.reference:
        return 'Reference';
      case DocumentCategory.general:
        return 'General';
    }
  }

  static List<DocumentPermission> _parsePermissions(String? permissionsStr) {
    if (permissionsStr == null || permissionsStr.isEmpty) return [];
    return permissionsStr.split(',')
        .map((p) => DocumentPermission.values.firstWhere(
              (perm) => perm.name == p.trim(),
              orElse: () => DocumentPermission.read,
            ))
        .toList();
  }

  static String _serializePermissions(List<DocumentPermission> permissions) {
    return permissions.map((p) => p.name).join(',');
  }

  static List<String> _parseStringList(String? str) {
    if (str == null || str.isEmpty) return [];
    return str.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  static Map<String, dynamic>? _parseMetadata(String metadataStr) {
    // Simple JSON parsing - in real app use proper JSON decode
    try {
      return {}; // Placeholder - implement JSON parsing
    } catch (e) {
      return null;
    }
  }

  static String _serializeMetadata(Map<String, dynamic> metadata) {
    // Simple JSON serialization - in real app use proper JSON encode
    return '{}'; // Placeholder - implement JSON serialization
  }

  static List<QuestionnaireQuestion>? _parseQuestions(String? questionsStr) {
    if (questionsStr == null || questionsStr.isEmpty) return null;
    // Implement JSON parsing for questions
    return [];
  }

  static String _serializeQuestions(List<QuestionnaireQuestion> questions) {
    // Implement JSON serialization for questions
    return '[]';
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        courseId,
        folderId,
        title,
        description,
        type,
        category,
        filePath,
        originalFileName,
        fileSize,
        mimeType,
        isCreatedInApp,
        accessLevel,
        permissions,
        paymentAmount,
        paymentCurrency,
        publicationStatus,
        publishedAt,
        requiredCourseIds,
        requiredDocumentIds,
        minimumGrade,
        allowedStudentIds,
        createdAt,
        updatedAt,
        downloadCount,
        viewCount,
        metadata,
        questions,
        allowStudentSubmissions,
        submissionDeadline,
      ];
}

class DocumentFolder extends Equatable {
  final String id;
  final String teacherId;
  final String? parentFolderId; // null for root folders
  final String name;
  final String? description;
  final FolderColor color;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int documentCount;

  const DocumentFolder({
    required this.id,
    required this.teacherId,
    this.parentFolderId,
    required this.name,
    this.description,
    this.color = FolderColor.blue,
    required this.createdAt,
    required this.updatedAt,
    this.documentCount = 0,
  });

  factory DocumentFolder.fromMap(Map<String, dynamic> map) {
    return DocumentFolder(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      parentFolderId: map['parent_folder_id'] as String?,
      name: map['name'] as String,
      description: map['description'] as String?,
      color: FolderColor.values.firstWhere(
        (c) => c.name == (map['color'] as String?),
        orElse: () => FolderColor.blue,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      documentCount: (map['document_count'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'parent_folder_id': parentFolderId,
      'name': name,
      'description': description,
      'color': color.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'document_count': documentCount,
    };
  }

  DocumentFolder copyWith({
    String? id,
    String? teacherId,
    String? parentFolderId,
    String? name,
    String? description,
    FolderColor? color,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? documentCount,
  }) {
    return DocumentFolder(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      parentFolderId: parentFolderId ?? this.parentFolderId,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      documentCount: documentCount ?? this.documentCount,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        parentFolderId,
        name,
        description,
        color,
        createdAt,
        updatedAt,
        documentCount,
      ];
}

class QuestionnaireQuestion extends Equatable {
  final String id;
  final int order;
  final QuestionType type;
  final String question;
  final List<String> options; // For multiple choice
  final bool required;
  final String? correctAnswer; // For quizzes
  final double? points;

  const QuestionnaireQuestion({
    required this.id,
    required this.order,
    required this.type,
    required this.question,
    this.options = const [],
    this.required = false,
    this.correctAnswer,
    this.points,
  });

  @override
  List<Object?> get props => [id, order, type, question, options, required, correctAnswer, points];
}

// Enums
enum DocumentType {
  syllabus,
  questionnaire,
  exam,
  general,
}

enum DocumentCategory {
  syllabus,
  lecture,
  assignment,
  exam,
  reference,
  general,
}

enum AccessLevel {
  public,      // Everyone can access
  restricted,  // Only students meeting requirements
  private,     // Only teacher
  premium,     // Requires payment
}

enum DocumentPermission {
  read,        // Can view
  download,    // Can download
  write,       // Can edit (for questionnaires)
  comment,     // Can add comments
}

enum PublicationStatus {
  draft,
  published,
  archived,
}

enum QuestionType {
  text,
  multipleChoice,
  checkbox,
  rating,
  date,
}

enum FolderColor {
  blue,
  green,
  orange,
  red,
  purple,
  gray,
}