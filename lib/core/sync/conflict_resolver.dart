import 'package:flutter/foundation.dart';
import 'sync_models.dart';
import '../models/course.dart';

/// Handles conflict resolution for sync operations
class ConflictResolver {
  static final ConflictResolver _instance = ConflictResolver._internal();
  factory ConflictResolver() => _instance;
  ConflictResolver._internal();

  static ConflictResolver get instance => _instance;

  /// Analyze a conflict and suggest resolution strategy
  ConflictAnalysisResult analyzeConflict(
    Map<String, dynamic> localData,
    Map<String, dynamic> serverData,
    String entityType,
  ) {
    debugPrint('🔍 [CONFLICT] Analyzing conflict for $entityType');

    final analysis = ConflictAnalysisResult(
      entityType: entityType,
      localData: localData,
      serverData: serverData,
      conflicts: _findConflicts(localData, serverData),
      timestamp: DateTime.now(),
    );

    // Determine suggested resolution based on conflict analysis
    analysis.suggestedResolution = _determineSuggestedResolution(analysis);

    debugPrint('📊 [CONFLICT] Found ${analysis.conflicts.length} conflicts');
    return analysis;
  }

  /// Auto-resolve conflict using specified strategy
  Map<String, dynamic> autoResolveConflict(
    Map<String, dynamic> localData,
    Map<String, dynamic> serverData,
    ConflictResolution strategy,
  ) {
    debugPrint('🔧 [CONFLICT] Auto-resolving with strategy: $strategy');

    switch (strategy) {
      case ConflictResolution.serverWins:
        return Map<String, dynamic>.from(serverData);

      case ConflictResolution.clientWins:
        return Map<String, dynamic>.from(localData);

      case ConflictResolution.manualMerge:
        throw Exception('Manual merge requires user intervention');

      case ConflictResolution.skipSync:
        return Map<String, dynamic>.from(localData);
    }
  }

  /// Merge course data with field-level conflict resolution
  Course mergeCourseData(
    Course localCourse,
    Course serverCourse,
    Map<String, ConflictResolution> fieldResolutions,
  ) {
    debugPrint('🔄 [CONFLICT] Merging course data: ${localCourse.id}');

    return Course(
      id: localCourse.id, // Always keep local ID
      teacherId: _resolveField('teacherId',
          localCourse.teacherId,
          serverCourse.teacherId,
          fieldResolutions['teacherId'] ?? ConflictResolution.clientWins),
      courseCode: _resolveField('courseCode',
          localCourse.courseCode,
          serverCourse.courseCode,
          fieldResolutions['courseCode'] ?? ConflictResolution.serverWins),
      courseName: _resolveField('courseName',
          localCourse.courseName,
          serverCourse.courseName,
          fieldResolutions['courseName'] ?? ConflictResolution.serverWins),
      department: _resolveField('department',
          localCourse.department,
          serverCourse.department,
          fieldResolutions['department'] ?? ConflictResolution.serverWins),
      semester: _resolveField('semester',
          localCourse.semester,
          serverCourse.semester,
          fieldResolutions['semester'] ?? ConflictResolution.serverWins),
      academicYear: _resolveField('academicYear',
          localCourse.academicYear,
          serverCourse.academicYear,
          fieldResolutions['academicYear'] ?? ConflictResolution.serverWins),
      credits: _resolveField('credits',
          localCourse.credits,
          serverCourse.credits,
          fieldResolutions['credits'] ?? ConflictResolution.serverWins),
      description: _resolveField('description',
          localCourse.description,
          serverCourse.description,
          fieldResolutions['description'] ?? ConflictResolution.serverWins),
      isActive: _resolveField('isActive',
          localCourse.isActive,
          serverCourse.isActive,
          fieldResolutions['isActive'] ?? ConflictResolution.clientWins),
      createdAt: localCourse.createdAt, // Keep original creation time
      updatedAt: DateTime.now(), // Set to merge time
      maxStudents: _resolveField('maxStudents',
          localCourse.maxStudents,
          serverCourse.maxStudents,
          fieldResolutions['maxStudents'] ?? ConflictResolution.serverWins),
      enrolledStudents: _resolveField('enrolledStudents',
          localCourse.enrolledStudents,
          serverCourse.enrolledStudents,
          fieldResolutions['enrolledStudents'] ?? ConflictResolution.serverWins),
      status: _resolveField('status',
          localCourse.status,
          serverCourse.status,
          fieldResolutions['status'] ?? ConflictResolution.serverWins),
      prerequisites: _resolveField('prerequisites',
          localCourse.prerequisites,
          serverCourse.prerequisites,
          fieldResolutions['prerequisites'] ?? ConflictResolution.serverWins),
      meetings: _resolveField('meetings',
          localCourse.meetings,
          serverCourse.meetings,
          fieldResolutions['meetings'] ?? ConflictResolution.serverWins),
      imageUrl: _resolveField('imageUrl',
          localCourse.imageUrl,
          serverCourse.imageUrl,
          fieldResolutions['imageUrl'] ?? ConflictResolution.serverWins),
      category: _resolveField('category',
          localCourse.category,
          serverCourse.category,
          fieldResolutions['category'] ?? ConflictResolution.serverWins),
      level: _resolveField('level',
          localCourse.level,
          serverCourse.level,
          fieldResolutions['level'] ?? ConflictResolution.serverWins),
    );
  }

  /// Generate user-friendly conflict description
  String generateConflictDescription(ConflictAnalysisResult analysis) {
    final buffer = StringBuffer();
    buffer.writeln('Conflict detected in ${analysis.entityType}:');
    buffer.writeln();

    for (final conflict in analysis.conflicts) {
      buffer.writeln('• ${conflict.fieldName}:');
      buffer.writeln('  Local: ${_formatValue(conflict.localValue)}');
      buffer.writeln('  Server: ${_formatValue(conflict.serverValue)}');
      buffer.writeln();
    }

    buffer.writeln('Suggested resolution: ${analysis.suggestedResolution?.name ?? 'Manual review'}');
    return buffer.toString();
  }

  /// Private helper methods

  List<FieldConflict> _findConflicts(
    Map<String, dynamic> localData,
    Map<String, dynamic> serverData,
  ) {
    final conflicts = <FieldConflict>[];

    // Compare all fields except sync metadata
    final fieldsToCompare = localData.keys.where((key) =>
      !key.startsWith('sync_') &&
      key != 'server_id' &&
      key != 'last_synced_at' &&
      key != 'conflict_data' &&
      key != 'is_dirty' &&
      key != 'retry_count' &&
      key != 'last_error' &&
      key != 'updated_at' && // We'll handle timestamps separately
      key != 'id' // Don't compare IDs
    );

    for (final fieldName in fieldsToCompare) {
      final localValue = localData[fieldName];
      final serverValue = serverData[fieldName];

      if (!_valuesEqual(localValue, serverValue)) {
        conflicts.add(FieldConflict(
          fieldName: fieldName,
          localValue: localValue,
          serverValue: serverValue,
          severity: _determineConflictSeverity(fieldName, localValue, serverValue),
        ));
      }
    }

    return conflicts;
  }

  bool _valuesEqual(dynamic localValue, dynamic serverValue) {
    // Handle null comparisons
    if (localValue == null && serverValue == null) return true;
    if (localValue == null || serverValue == null) return false;

    // For lists, compare contents
    if (localValue is List && serverValue is List) {
      if (localValue.length != serverValue.length) return false;
      for (int i = 0; i < localValue.length; i++) {
        if (!_valuesEqual(localValue[i], serverValue[i])) return false;
      }
      return true;
    }

    // Direct comparison for other types
    return localValue == serverValue;
  }

  ConflictSeverity _determineConflictSeverity(
    String fieldName,
    dynamic localValue,
    dynamic serverValue,
  ) {
    // Critical fields that should not be automatically resolved
    const criticalFields = [
      'course_code', 'course_name', 'department', 'teacher_id'
    ];

    // Important fields that need careful consideration
    const importantFields = [
      'semester', 'academic_year', 'credits', 'max_students', 'status'
    ];

    if (criticalFields.contains(fieldName)) {
      return ConflictSeverity.critical;
    } else if (importantFields.contains(fieldName)) {
      return ConflictSeverity.important;
    } else {
      return ConflictSeverity.minor;
    }
  }

  ConflictResolution _determineSuggestedResolution(ConflictAnalysisResult analysis) {
    // If there are critical conflicts, suggest manual merge
    final hasCriticalConflicts = analysis.conflicts.any(
      (conflict) => conflict.severity == ConflictSeverity.critical
    );

    if (hasCriticalConflicts) {
      return ConflictResolution.manualMerge;
    }

    // If only minor conflicts, suggest server wins (assuming server is authoritative)
    final hasOnlyMinorConflicts = analysis.conflicts.every(
      (conflict) => conflict.severity == ConflictSeverity.minor
    );

    if (hasOnlyMinorConflicts) {
      return ConflictResolution.serverWins;
    }

    // For mixed importance levels, suggest manual merge
    return ConflictResolution.manualMerge;
  }

  T _resolveField<T>(
    String fieldName,
    T localValue,
    T serverValue,
    ConflictResolution resolution,
  ) {
    switch (resolution) {
      case ConflictResolution.serverWins:
        return serverValue;
      case ConflictResolution.clientWins:
        return localValue;
      case ConflictResolution.manualMerge:
        // For manual merge, default to server value
        // In a real UI, this would present both options to user
        return serverValue;
      case ConflictResolution.skipSync:
        return localValue;
    }
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'null';
    if (value is String) return '"$value"';
    if (value is List) return '[${value.join(', ')}]';
    return value.toString();
  }
}

/// Result of conflict analysis
class ConflictAnalysisResult {
  final String entityType;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> serverData;
  final List<FieldConflict> conflicts;
  final DateTime timestamp;
  ConflictResolution? suggestedResolution;

  ConflictAnalysisResult({
    required this.entityType,
    required this.localData,
    required this.serverData,
    required this.conflicts,
    required this.timestamp,
    this.suggestedResolution,
  });

  bool get hasConflicts => conflicts.isNotEmpty;

  bool get hasCriticalConflicts => conflicts.any(
    (conflict) => conflict.severity == ConflictSeverity.critical
  );

  bool get hasOnlyMinorConflicts => conflicts.isNotEmpty && conflicts.every(
    (conflict) => conflict.severity == ConflictSeverity.minor
  );

  Map<String, dynamic> toJson() {
    return {
      'entity_type': entityType,
      'local_data': localData,
      'server_data': serverData,
      'conflicts': conflicts.map((c) => c.toJson()).toList(),
      'timestamp': timestamp.toIso8601String(),
      'suggested_resolution': suggestedResolution?.name,
    };
  }

  static ConflictAnalysisResult fromJson(Map<String, dynamic> json) {
    return ConflictAnalysisResult(
      entityType: json['entity_type'] as String,
      localData: json['local_data'] as Map<String, dynamic>,
      serverData: json['server_data'] as Map<String, dynamic>,
      conflicts: (json['conflicts'] as List)
          .map((c) => FieldConflict.fromJson(c as Map<String, dynamic>))
          .toList(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      suggestedResolution: json['suggested_resolution'] != null
          ? ConflictResolution.values.firstWhere(
              (r) => r.name == json['suggested_resolution']
            )
          : null,
    );
  }
}

/// Represents a conflict in a specific field
class FieldConflict {
  final String fieldName;
  final dynamic localValue;
  final dynamic serverValue;
  final ConflictSeverity severity;

  const FieldConflict({
    required this.fieldName,
    required this.localValue,
    required this.serverValue,
    required this.severity,
  });

  Map<String, dynamic> toJson() {
    return {
      'field_name': fieldName,
      'local_value': localValue,
      'server_value': serverValue,
      'severity': severity.name,
    };
  }

  static FieldConflict fromJson(Map<String, dynamic> json) {
    return FieldConflict(
      fieldName: json['field_name'] as String,
      localValue: json['local_value'],
      serverValue: json['server_value'],
      severity: ConflictSeverity.values.firstWhere(
        (s) => s.name == json['severity']
      ),
    );
  }
}

/// Severity levels for conflicts
enum ConflictSeverity {
  minor,      // Can be auto-resolved
  important,  // Needs careful consideration
  critical,   // Requires manual resolution
}