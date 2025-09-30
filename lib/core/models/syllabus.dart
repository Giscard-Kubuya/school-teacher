import 'package:equatable/equatable.dart';

class Syllabus extends Equatable {
  final String id;
  final String courseId;
  final String title;
  final String? description;
  final String filePath;
  final int? fileSize;
  final String? fileType;
  final bool isPaid;
  final double price;
  final int downloadCount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Syllabus({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.filePath,
    this.fileSize,
    this.fileType,
    this.isPaid = false,
    this.price = 0.0,
    this.downloadCount = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Syllabus.fromMap(Map<String, dynamic> map) {
    return Syllabus(
      id: map['id'] as String,
      courseId: map['course_id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      filePath: map['file_path'] as String,
      fileSize: map['file_size'] as int?,
      fileType: map['file_type'] as String?,
      isPaid: (map['is_paid'] as int?) == 1,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      downloadCount: (map['download_count'] as int?) ?? 0,
      isActive: (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'course_id': courseId,
      'title': title,
      'description': description,
      'file_path': filePath,
      'file_size': fileSize,
      'file_type': fileType,
      'is_paid': isPaid ? 1 : 0,
      'price': price,
      'download_count': downloadCount,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Syllabus copyWith({
    String? id,
    String? courseId,
    String? title,
    String? description,
    String? filePath,
    int? fileSize,
    String? fileType,
    bool? isPaid,
    double? price,
    int? downloadCount,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Syllabus(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: description ?? this.description,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      fileType: fileType ?? this.fileType,
      isPaid: isPaid ?? this.isPaid,
      price: price ?? this.price,
      downloadCount: downloadCount ?? this.downloadCount,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get formattedPrice {
    if (!isPaid || price == 0.0) return 'Free';
    return '\$${price.toStringAsFixed(2)}';
  }

  String get formattedFileSize {
    if (fileSize == null) return 'Unknown size';

    if (fileSize! < 1024) {
      return '${fileSize!} B';
    } else if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  @override
  List<Object?> get props => [
        id,
        courseId,
        title,
        description,
        filePath,
        fileSize,
        fileType,
        isPaid,
        price,
        downloadCount,
        isActive,
        createdAt,
        updatedAt,
      ];

  @override
  String toString() {
    return 'Syllabus(id: $id, title: $title, courseId: $courseId, isPaid: $isPaid, price: $price)';
  }
}