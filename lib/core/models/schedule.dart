import 'package:equatable/equatable.dart';

class Schedule extends Equatable {
  final String id;
  final String teacherId;
  final String title;
  final String? description;
  final ScheduleType type;
  final DateTime startTime;
  final DateTime endTime;
  final String? location;
  final String? courseId;
  final String? courseName;
  final bool isRecurring;
  final RecurrencePattern? recurrencePattern;
  final ScheduleStatus status;
  final int? maxParticipants;
  final int currentParticipants;
  final List<String> participantIds;
  final String? meetingUrl;
  final String? notes;
  final List<String> attachments;
  final SchedulePriority priority;
  final String? color;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const Schedule({
    required this.id,
    required this.teacherId,
    required this.title,
    this.description,
    required this.type,
    required this.startTime,
    required this.endTime,
    this.location,
    this.courseId,
    this.courseName,
    this.isRecurring = false,
    this.recurrencePattern,
    this.status = ScheduleStatus.scheduled,
    this.maxParticipants,
    this.currentParticipants = 0,
    this.participantIds = const [],
    this.meetingUrl,
    this.notes,
    this.attachments = const [],
    this.priority = SchedulePriority.medium,
    this.color,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  factory Schedule.fromMap(Map<String, dynamic> map) {
    return Schedule(
      id: map['id'] as String,
      teacherId: map['teacher_id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      type: ScheduleType.values.firstWhere(
        (t) => t.name == (map['type'] as String),
        orElse: () => ScheduleType.lecture,
      ),
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      location: map['location'] as String?,
      courseId: map['course_id'] as String?,
      courseName: map['course_name'] as String?,
      isRecurring: (map['is_recurring'] as int?) == 1,
      recurrencePattern: map['recurrence_pattern'] != null
          ? RecurrencePattern.fromJson(map['recurrence_pattern'] as String)
          : null,
      status: ScheduleStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String?),
        orElse: () => ScheduleStatus.scheduled,
      ),
      maxParticipants: map['max_participants'] as int?,
      currentParticipants: (map['current_participants'] as int?) ?? 0,
      participantIds: _parseStringOrList(map['participant_ids']),
      meetingUrl: map['meeting_url'] as String?,
      notes: map['notes'] as String?,
      attachments: _parseStringOrList(map['attachments']),
      priority: SchedulePriority.values.firstWhere(
        (p) => p.name == (map['priority'] as String?),
        orElse: () => SchedulePriority.medium,
      ),
      color: map['color'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isActive: (map['is_active'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'title': title,
      'description': description,
      'type': type.name,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'location': location,
      'course_id': courseId,
      'course_name': courseName,
      'is_recurring': isRecurring ? 1 : 0,
      'recurrence_pattern': recurrencePattern?.toJson(),
      'status': status.name,
      'max_participants': maxParticipants,
      'current_participants': currentParticipants,
      'participant_ids': participantIds.join(','),
      'meeting_url': meetingUrl,
      'notes': notes,
      'attachments': attachments.join(','),
      'priority': priority.name,
      'color': color,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  /// Convert to API format for server communication
  Map<String, dynamic> toApiMap({Map<String, dynamic>? syncMetadata}) {
    final apiMap = {
      'id': id,
      'teacher_id': teacherId,
      'title': title,
      'description': description,
      'type': type.name,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'location': location,
      'course_id': courseId,
      'course_name': courseName,
      'is_recurring': isRecurring,
      'recurrence_pattern': recurrencePattern?.toJson(),
      'status': status.name,
      'max_participants': maxParticipants,
      'current_participants': currentParticipants,
      'participant_ids': participantIds,
      'meeting_url': meetingUrl,
      'notes': notes,
      'attachments': attachments,
      'priority': priority.name,
      'color': color,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive,
    };

    // Add sync metadata if provided (required for server sync operations)
    if (syncMetadata != null) {
      apiMap.addAll({
        'sync_status': syncMetadata['sync_status'],
        'sync_version': syncMetadata['sync_version'],
        'is_dirty': syncMetadata['is_dirty'],
        'last_synced_at': syncMetadata['last_synced_at'],
        'server_id': syncMetadata['server_id'],
      });
    }

    return apiMap;
  }

  Schedule copyWith({
    String? id,
    String? teacherId,
    String? title,
    String? description,
    ScheduleType? type,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
    String? courseId,
    String? courseName,
    bool? isRecurring,
    RecurrencePattern? recurrencePattern,
    ScheduleStatus? status,
    int? maxParticipants,
    int? currentParticipants,
    List<String>? participantIds,
    String? meetingUrl,
    String? notes,
    List<String>? attachments,
    SchedulePriority? priority,
    String? color,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return Schedule(
      id: id ?? this.id,
      teacherId: teacherId ?? this.teacherId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrencePattern: recurrencePattern ?? this.recurrencePattern,
      status: status ?? this.status,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      currentParticipants: currentParticipants ?? this.currentParticipants,
      participantIds: participantIds ?? this.participantIds,
      meetingUrl: meetingUrl ?? this.meetingUrl,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      priority: priority ?? this.priority,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        teacherId,
        title,
        description,
        type,
        startTime,
        endTime,
        location,
        courseId,
        courseName,
        isRecurring,
        recurrencePattern,
        status,
        maxParticipants,
        currentParticipants,
        participantIds,
        meetingUrl,
        notes,
        attachments,
        priority,
        color,
        createdAt,
        updatedAt,
        isActive,
      ];

  // Helper methods
  Duration get duration => endTime.difference(startTime);

  String get durationDisplay {
    final dur = duration;
    final hours = dur.inHours;
    final minutes = dur.inMinutes % 60;

    if (hours == 0) {
      return '${minutes}min';
    } else if (minutes == 0) {
      return '${hours}h';
    } else {
      return '${hours}h ${minutes}min';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case ScheduleStatus.scheduled:
        return 'Scheduled';
      case ScheduleStatus.inProgress:
        return 'In Progress';
      case ScheduleStatus.completed:
        return 'Completed';
      case ScheduleStatus.cancelled:
        return 'Cancelled';
      case ScheduleStatus.postponed:
        return 'Postponed';
    }
  }

  String get typeDisplayName {
    switch (type) {
      case ScheduleType.lecture:
        return 'Lecture';
      case ScheduleType.lab:
        return 'Lab Session';
      case ScheduleType.tutorial:
        return 'Tutorial';
      case ScheduleType.exam:
        return 'Exam';
      case ScheduleType.meeting:
        return 'Meeting';
      case ScheduleType.seminar:
        return 'Seminar';
      case ScheduleType.consultation:
        return 'Consultation';
      case ScheduleType.conference:
        return 'Conference';
      case ScheduleType.workshop:
        return 'Workshop';
      case ScheduleType.break_time:
        return 'Break';
      case ScheduleType.office_hours:
        return 'Office Hours';
      case ScheduleType.other:
        return 'Other';
    }
  }

  String get priorityDisplayName {
    switch (priority) {
      case SchedulePriority.low:
        return 'Low';
      case SchedulePriority.medium:
        return 'Medium';
      case SchedulePriority.high:
        return 'High';
      case SchedulePriority.urgent:
        return 'Urgent';
    }
  }

  bool get isUpcoming {
    final now = DateTime.now();
    return startTime.isAfter(now) && status == ScheduleStatus.scheduled;
  }

  bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime) && status == ScheduleStatus.inProgress;
  }

  bool get isPast {
    final now = DateTime.now();
    return endTime.isBefore(now);
  }

  bool get isToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduleDate = DateTime(startTime.year, startTime.month, startTime.day);
    return scheduleDate == today;
  }

  bool get hasParticipantLimit => maxParticipants != null;

  bool get isFullyBooked => hasParticipantLimit && currentParticipants >= maxParticipants!;

  double get participantPercentage {
    if (!hasParticipantLimit || maxParticipants == 0) return 0;
    return (currentParticipants / maxParticipants!) * 100;
  }

  String get timeDisplay {
    final startHour = startTime.hour.toString().padLeft(2, '0');
    final startMinute = startTime.minute.toString().padLeft(2, '0');
    final endHour = endTime.hour.toString().padLeft(2, '0');
    final endMinute = endTime.minute.toString().padLeft(2, '0');
    return '$startHour:$startMinute - $endHour:$endMinute';
  }

  String get dateDisplay {
    final months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${startTime.day} ${months[startTime.month]} ${startTime.year}';
  }

  String get dayOfWeek {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[startTime.weekday - 1];
  }

  /// Helper method to parse string or list format for participant_ids and attachments
  static List<String> _parseStringOrList(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      // Handle array format from API
      return value.cast<String>().where((item) => item.isNotEmpty).toList();
    } else if (value is String) {
      // Handle comma-separated string format
      return value.split(',').where((item) => item.isNotEmpty).toList();
    }

    return [];
  }
}

class RecurrencePattern extends Equatable {
  final RecurrenceType type;
  final int interval;
  final List<int> daysOfWeek; // 1-7 (Monday-Sunday)
  final int? dayOfMonth;
  final DateTime? endDate;
  final int? occurrences;

  const RecurrencePattern({
    required this.type,
    this.interval = 1,
    this.daysOfWeek = const [],
    this.dayOfMonth,
    this.endDate,
    this.occurrences,
  });

  factory RecurrencePattern.fromJson(String json) {
    // Simple JSON parsing - in production, use a proper JSON library
    final parts = json.split('|');
    return RecurrencePattern(
      type: RecurrenceType.values.firstWhere(
        (t) => t.name == parts[0],
        orElse: () => RecurrenceType.weekly,
      ),
      interval: int.tryParse(parts.length > 1 ? parts[1] : '1') ?? 1,
      daysOfWeek: parts.length > 2 && parts[2].isNotEmpty
          ? parts[2].split(',').map((d) => int.tryParse(d) ?? 1).toList()
          : [],
      dayOfMonth: parts.length > 3 ? int.tryParse(parts[3]) : null,
      endDate: parts.length > 4 && parts[4].isNotEmpty
          ? DateTime.tryParse(parts[4])
          : null,
      occurrences: parts.length > 5 ? int.tryParse(parts[5]) : null,
    );
  }

  String toJson() {
    return [
      type.name,
      interval.toString(),
      daysOfWeek.join(','),
      dayOfMonth?.toString() ?? '',
      endDate?.toIso8601String() ?? '',
      occurrences?.toString() ?? '',
    ].join('|');
  }

  @override
  List<Object?> get props => [type, interval, daysOfWeek, dayOfMonth, endDate, occurrences];

  String get displayName {
    switch (type) {
      case RecurrenceType.daily:
        return interval == 1 ? 'Daily' : 'Every $interval days';
      case RecurrenceType.weekly:
        if (interval == 1 && daysOfWeek.length == 1) {
          const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
          return 'Weekly on ${dayNames[daysOfWeek.first - 1]}';
        }
        return interval == 1 ? 'Weekly' : 'Every $interval weeks';
      case RecurrenceType.monthly:
        return interval == 1 ? 'Monthly' : 'Every $interval months';
      case RecurrenceType.yearly:
        return interval == 1 ? 'Yearly' : 'Every $interval years';
    }
  }
}

enum ScheduleType {
  lecture,
  lab,
  tutorial,
  exam,
  meeting,
  seminar,
  consultation,
  conference,
  workshop,
  break_time,
  office_hours,
  other,
}

enum ScheduleStatus {
  scheduled,
  inProgress,
  completed,
  cancelled,
  postponed,
}

enum SchedulePriority {
  low,
  medium,
  high,
  urgent,
}

enum RecurrenceType {
  daily,
  weekly,
  monthly,
  yearly,
}

// Additional model for schedule conflicts and availability
class ScheduleConflict extends Equatable {
  final String id;
  final String schedule1Id;
  final String schedule2Id;
  final DateTime conflictStart;
  final DateTime conflictEnd;
  final ConflictType type;
  final ConflictSeverity severity;

  const ScheduleConflict({
    required this.id,
    required this.schedule1Id,
    required this.schedule2Id,
    required this.conflictStart,
    required this.conflictEnd,
    required this.type,
    required this.severity,
  });

  @override
  List<Object?> get props => [
        id,
        schedule1Id,
        schedule2Id,
        conflictStart,
        conflictEnd,
        type,
        severity,
      ];
}

enum ConflictType {
  timeOverlap,
  locationConflict,
  resourceConflict,
}

enum ConflictSeverity {
  minor,
  major,
  critical,
}

// Model for time slots and availability
class TimeSlot extends Equatable {
  final DateTime startTime;
  final DateTime endTime;
  final bool isAvailable;
  final String? reason;

  const TimeSlot({
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    this.reason,
  });

  @override
  List<Object?> get props => [startTime, endTime, isAvailable, reason];

  Duration get duration => endTime.difference(startTime);

  bool overlaps(TimeSlot other) {
    return startTime.isBefore(other.endTime) && endTime.isAfter(other.startTime);
  }
}