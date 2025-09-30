import 'package:flutter/foundation.dart';

enum TransactionType {
  received,
  sent,
  refund,
  fee,
  penalty
}

enum TransactionStatus {
  pending,
  completed,
  failed,
  cancelled
}

enum PaymentMethod {
  cash,
  bankTransfer,
  mobilePayment,
  onlinePayment,
  other
}

class Balance {
  final String id;
  final String teacherId;
  final double amount;
  final String currency;
  final DateTime lastUpdated;
  final bool isVisible;

  const Balance({
    required this.id,
    required this.teacherId,
    required this.amount,
    required this.currency,
    required this.lastUpdated,
    this.isVisible = false,
  });

  Balance copyWith({
    String? id,
    String? teacherId,
    double? amount,
    String? currency,
    DateTime? lastUpdated,
    bool? isVisible,
  }) {
    return Balance(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isVisible: isVisible ?? this.isVisible,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'amount': amount,
      'currency': currency,
      'lastUpdated': lastUpdated.toIso8601String(),
      'isVisible': isVisible,
    };
  }

  factory Balance.fromJson(Map<String, dynamic> json) {
    return Balance(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      isVisible: json['isVisible'] as bool? ?? false,
    );
  }

  String get formattedAmount {
    if (currency == 'USD') {
      return '\$${amount.toStringAsFixed(2)}';
    } else if (currency == 'EUR') {
      return '€${amount.toStringAsFixed(2)}';
    } else if (currency == 'GBP') {
      return '£${amount.toStringAsFixed(2)}';
    } else if (currency == 'XOF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'XAF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'MAD') {
      return '${amount.toStringAsFixed(2)} MAD';
    }
    return '${amount.toStringAsFixed(2)} $currency';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Balance &&
        other.id == id &&
        other.teacherId == teacherId &&
        other.amount == amount &&
        other.currency == currency &&
        other.lastUpdated == lastUpdated &&
        other.isVisible == isVisible;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      teacherId,
      amount,
      currency,
      lastUpdated,
      isVisible,
    );
  }
}

class Transaction {
  final String id;
  final String teacherId;
  final TransactionType type;
  final double amount;
  final String currency;
  final String? description;
  final String? reference;
  final TransactionStatus status;
  final PaymentMethod paymentMethod;
  final String? relatedStudentId;
  final String? relatedCourseId;
  final String? relatedSyllabusId;
  final String? fromAccountId;
  final String? toAccountId;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime updatedAt;

  const Transaction({
    required this.id,
    required this.teacherId,
    required this.type,
    required this.amount,
    required this.currency,
    this.description,
    this.reference,
    required this.status,
    required this.paymentMethod,
    this.relatedStudentId,
    this.relatedCourseId,
    this.relatedSyllabusId,
    this.fromAccountId,
    this.toAccountId,
    this.metadata,
    required this.createdAt,
    this.completedAt,
    required this.updatedAt,
  });

  Transaction copyWith({
    String? id,
    String? teacherId,
    TransactionType? type,
    double? amount,
    String? currency,
    String? description,
    String? reference,
    TransactionStatus? status,
    PaymentMethod? paymentMethod,
    String? relatedStudentId,
    String? relatedCourseId,
    String? relatedSyllabusId,
    String? fromAccountId,
    String? toAccountId,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      reference: reference ?? this.reference,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      relatedStudentId: relatedStudentId ?? this.relatedStudentId,
      relatedCourseId: relatedCourseId ?? this.relatedCourseId,
      relatedSyllabusId: relatedSyllabusId ?? this.relatedSyllabusId,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      toAccountId: toAccountId ?? this.toAccountId,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Database storage (using snake_case for SQLite)
  // IMPORTANT: field names must match finance_transactions table schema
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'transaction_type': type.name, // database uses transaction_type
      'amount': amount,
      'currency': currency,
      'description': description,
      'reference_number': reference, // database uses reference_number
      'status': status.name,
      'payment_method': paymentMethod.name,
      'student_id': relatedStudentId, // database uses student_id
      'course_id': relatedCourseId, // database uses course_id
      'syllabus_id': relatedSyllabusId, // database uses syllabus_id
      'from_account_id': fromAccountId,
      'to_account_id': toAccountId,
      'notes': metadata?.toString(), // database uses notes for metadata
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      type: TransactionType.values.firstWhere(
        (e) => e.name == (map['transaction_type'] ?? map['type']),
        orElse: () => TransactionType.received,
      ),
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'USD',
      description: map['description'] as String?,
      reference: (map['reference_number'] ?? map['reference']) as String?,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TransactionStatus.pending,
      ),
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == map['payment_method'],
        orElse: () => PaymentMethod.other,
      ),
      relatedStudentId: (map['student_id'] ?? map['related_student_id']) as String?,
      relatedCourseId: (map['course_id'] ?? map['related_course_id']) as String?,
      relatedSyllabusId: (map['syllabus_id'] ?? map['related_syllabus_id']) as String?,
      fromAccountId: map['from_account_id'] as String?,
      toAccountId: map['to_account_id'] as String?,
      metadata: map['notes'] != null || map['metadata'] != null
          ? (map['metadata'] as Map<String, dynamic>? ?? {})
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: (map['completed_at'] ?? map['processed_at']) != null
          ? DateTime.parse((map['completed_at'] ?? map['processed_at']) as String)
          : null,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  // API communication (using camelCase for JSON)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'type': type.name,
      'amount': amount,
      'currency': currency,
      'description': description,
      'reference': reference,
      'status': status.name,
      'paymentMethod': paymentMethod.name,
      'relatedStudentId': relatedStudentId,
      'relatedCourseId': relatedCourseId,
      'relatedSyllabusId': relatedSyllabusId,
      'fromAccountId': fromAccountId,
      'toAccountId': toAccountId,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // API format for server communication
  Map<String, dynamic> toApiMap({Map<String, dynamic>? syncMetadata}) {
    final map = toJson();
    if (syncMetadata != null) {
      map.addAll(syncMetadata);
    }
    return map;
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      type: TransactionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => TransactionType.received,
      ),
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      description: json['description'] as String?,
      reference: json['reference'] as String?,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TransactionStatus.pending,
      ),
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == json['paymentMethod'],
        orElse: () => PaymentMethod.other,
      ),
      relatedStudentId: json['relatedStudentId'] as String?,
      relatedCourseId: json['relatedCourseId'] as String?,
      relatedSyllabusId: json['relatedSyllabusId'] as String?,
      fromAccountId: json['fromAccountId'] as String?,
      toAccountId: json['toAccountId'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  String get formattedAmount {
    if (currency == 'USD') {
      return '\$${amount.toStringAsFixed(2)}';
    } else if (currency == 'EUR') {
      return '€${amount.toStringAsFixed(2)}';
    } else if (currency == 'GBP') {
      return '£${amount.toStringAsFixed(2)}';
    } else if (currency == 'XOF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'XAF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'MAD') {
      return '${amount.toStringAsFixed(2)} MAD';
    }
    return '${amount.toStringAsFixed(2)} $currency';
  }

  String get typeDisplayName {
    switch (type) {
      case TransactionType.received:
        return 'Received';
      case TransactionType.sent:
        return 'Sent';
      case TransactionType.refund:
        return 'Refund';
      case TransactionType.fee:
        return 'Fee';
      case TransactionType.penalty:
        return 'Penalty';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.completed:
        return 'Completed';
      case TransactionStatus.failed:
        return 'Failed';
      case TransactionStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get paymentMethodDisplayName {
    switch (paymentMethod) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.mobilePayment:
        return 'Mobile Payment';
      case PaymentMethod.onlinePayment:
        return 'Online Payment';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  bool get isIncoming => type == TransactionType.received || type == TransactionType.refund;
  bool get isOutgoing => type == TransactionType.sent || type == TransactionType.fee || type == TransactionType.penalty;
  bool get isPending => status == TransactionStatus.pending;
  bool get isCompleted => status == TransactionStatus.completed;
  bool get hasFailed => status == TransactionStatus.failed || status == TransactionStatus.cancelled;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Transaction &&
        other.id == id &&
        other.teacherId == teacherId &&
        other.type == type &&
        other.amount == amount &&
        other.currency == currency &&
        other.description == description &&
        other.reference == reference &&
        other.status == status &&
        other.paymentMethod == paymentMethod &&
        other.relatedStudentId == relatedStudentId &&
        other.relatedCourseId == relatedCourseId &&
        other.relatedSyllabusId == relatedSyllabusId &&
        other.fromAccountId == fromAccountId &&
        other.toAccountId == toAccountId &&
        mapEquals(other.metadata, metadata) &&
        other.createdAt == createdAt &&
        other.completedAt == completedAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      teacherId,
      type,
      amount,
      currency,
      description,
      reference,
      status,
      paymentMethod,
      relatedStudentId,
      relatedCourseId,
      relatedSyllabusId,
      fromAccountId,
      toAccountId,
      metadata,
      createdAt,
      completedAt,
      updatedAt,
    );
  }
}

class PaymentRequest {
  final String id;
  final String teacherId;
  final String studentId;
  final String? courseId;
  final String? syllabusId;
  final double amount;
  final String currency;
  final String description;
  final PaymentMethod? preferredMethod;
  final DateTime dueDate;
  final bool isPaid;
  final String? transactionId;
  final DateTime createdAt;
  final DateTime? paidAt;
  final DateTime updatedAt;

  const PaymentRequest({
    required this.id,
    required this.teacherId,
    required this.studentId,
    this.courseId,
    this.syllabusId,
    required this.amount,
    required this.currency,
    required this.description,
    this.preferredMethod,
    required this.dueDate,
    this.isPaid = false,
    this.transactionId,
    required this.createdAt,
    this.paidAt,
    required this.updatedAt,
  });

  PaymentRequest copyWith({
    String? id,
    String? teacherId,
    String? studentId,
    String? courseId,
    String? syllabusId,
    double? amount,
    String? currency,
    String? description,
    PaymentMethod? preferredMethod,
    DateTime? dueDate,
    bool? isPaid,
    String? transactionId,
    DateTime? createdAt,
    DateTime? paidAt,
    DateTime? updatedAt,
  }) {
    return PaymentRequest(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      studentId: studentId ?? this.studentId,
      courseId: courseId ?? this.courseId,
      syllabusId: syllabusId ?? this.syllabusId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      preferredMethod: preferredMethod ?? this.preferredMethod,
      dueDate: dueDate ?? this.dueDate,
      isPaid: isPaid ?? this.isPaid,
      transactionId: transactionId ?? this.transactionId,
      createdAt: createdAt ?? this.createdAt,
      paidAt: paidAt ?? this.paidAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacherId': teacherId,
      'studentId': studentId,
      'courseId': courseId,
      'syllabusId': syllabusId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'preferredMethod': preferredMethod?.name,
      'dueDate': dueDate.toIso8601String(),
      'isPaid': isPaid,
      'transactionId': transactionId,
      'createdAt': createdAt.toIso8601String(),
      'paidAt': paidAt?.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PaymentRequest.fromJson(Map<String, dynamic> json) {
    return PaymentRequest(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      studentId: json['studentId'] as String,
      courseId: json['courseId'] as String?,
      syllabusId: json['syllabusId'] as String?,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      description: json['description'] as String,
      preferredMethod: json['preferredMethod'] != null
          ? PaymentMethod.values.firstWhere(
              (e) => e.name == json['preferredMethod'],
              orElse: () => PaymentMethod.other,
            )
          : null,
      dueDate: DateTime.parse(json['dueDate'] as String),
      isPaid: json['isPaid'] as bool? ?? false,
      transactionId: json['transactionId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      paidAt: json['paidAt'] != null
          ? DateTime.parse(json['paidAt'] as String)
          : null,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  String get formattedAmount {
    if (currency == 'USD') {
      return '\$${amount.toStringAsFixed(2)}';
    } else if (currency == 'EUR') {
      return '€${amount.toStringAsFixed(2)}';
    } else if (currency == 'GBP') {
      return '£${amount.toStringAsFixed(2)}';
    } else if (currency == 'XOF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'XAF') {
      return '${amount.toStringAsFixed(0)} FCFA';
    } else if (currency == 'MAD') {
      return '${amount.toStringAsFixed(2)} MAD';
    }
    return '${amount.toStringAsFixed(2)} $currency';
  }

  bool get isOverdue => !isPaid && DateTime.now().isAfter(dueDate);
  bool get isDueSoon => !isPaid && DateTime.now().add(const Duration(days: 7)).isAfter(dueDate);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PaymentRequest &&
        other.id == id &&
        other.teacherId == teacherId &&
        other.studentId == studentId &&
        other.courseId == courseId &&
        other.syllabusId == syllabusId &&
        other.amount == amount &&
        other.currency == currency &&
        other.description == description &&
        other.preferredMethod == preferredMethod &&
        other.dueDate == dueDate &&
        other.isPaid == isPaid &&
        other.transactionId == transactionId &&
        other.createdAt == createdAt &&
        other.paidAt == paidAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      teacherId,
      studentId,
      courseId,
      syllabusId,
      amount,
      currency,
      description,
      preferredMethod,
      dueDate,
      isPaid,
      transactionId,
      createdAt,
      paidAt,
      updatedAt,
    );
  }
}