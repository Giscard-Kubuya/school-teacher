import 'dart:async';
import 'package:flutter/foundation.dart';
import 'database_service.dart';
import '../models/schedule.dart';
import '../sync/schedule_sync_service.dart';
import '../sync/sync_models.dart';

class ScheduleService {
  static final ScheduleService _instance = ScheduleService._internal();
  factory ScheduleService() => _instance;
  ScheduleService._internal();

  static ScheduleService get instance => _instance;

  final DatabaseService _db = DatabaseService.instance;
  ScheduleSyncService? _syncService;

  ScheduleSyncService get syncService {
    _syncService ??= ScheduleSyncService.instance;
    return _syncService!;
  }

  // Create tables and ensure they exist
  Future<void> _ensureTablesExist() async {
    final db = await _db.database;

    // Create schedules table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schedules (
        id TEXT PRIMARY KEY,
        teacher_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        type TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        location TEXT,
        course_id TEXT,
        course_name TEXT,
        is_recurring INTEGER DEFAULT 0,
        recurrence_pattern TEXT,
        status TEXT DEFAULT 'scheduled',
        max_participants INTEGER,
        current_participants INTEGER DEFAULT 0,
        participant_ids TEXT,
        meeting_url TEXT,
        notes TEXT,
        attachments TEXT,
        priority TEXT DEFAULT 'medium',
        color TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER DEFAULT 1,
        sync_status TEXT DEFAULT 'pending',
        last_synced_at TEXT,
        sync_version INTEGER DEFAULT 1,
        is_dirty INTEGER DEFAULT 1,
        conflict_data TEXT,
        sync_hash TEXT,
        retry_count INTEGER DEFAULT 0,
        last_error TEXT,
        server_id TEXT,
        FOREIGN KEY (teacher_id) REFERENCES teachers (id),
        FOREIGN KEY (course_id) REFERENCES courses (id)
      )
    ''');

    // Create schedule_participants table for better participant management
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schedule_participants (
        id TEXT PRIMARY KEY,
        schedule_id TEXT NOT NULL,
        participant_id TEXT NOT NULL,
        participant_type TEXT DEFAULT 'student',
        joined_at TEXT NOT NULL,
        status TEXT DEFAULT 'enrolled',
        FOREIGN KEY (schedule_id) REFERENCES schedules (id) ON DELETE CASCADE,
        UNIQUE(schedule_id, participant_id)
      )
    ''');

    // Create schedule_conflicts table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schedule_conflicts (
        id TEXT PRIMARY KEY,
        schedule_1_id TEXT NOT NULL,
        schedule_2_id TEXT NOT NULL,
        conflict_start TEXT NOT NULL,
        conflict_end TEXT NOT NULL,
        type TEXT NOT NULL,
        severity TEXT NOT NULL,
        resolved INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (schedule_1_id) REFERENCES schedules (id) ON DELETE CASCADE,
        FOREIGN KEY (schedule_2_id) REFERENCES schedules (id) ON DELETE CASCADE
      )
    ''');

    // Create recurring_schedule_instances table for tracking individual instances
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_schedule_instances (
        id TEXT PRIMARY KEY,
        parent_schedule_id TEXT NOT NULL,
        instance_date TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        is_cancelled INTEGER DEFAULT 0,
        is_modified INTEGER DEFAULT 0,
        modified_title TEXT,
        modified_location TEXT,
        modified_notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (parent_schedule_id) REFERENCES schedules (id) ON DELETE CASCADE,
        UNIQUE(parent_schedule_id, instance_date)
      )
    ''');

    // Add missing columns if they don't exist
    await _addColumnIfNotExists(db, 'schedules', 'course_name', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'max_participants', 'INTEGER');
    await _addColumnIfNotExists(
        db, 'schedules', 'current_participants', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'schedules', 'participant_ids', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'meeting_url', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'attachments', 'TEXT');
    await _addColumnIfNotExists(
        db, 'schedules', 'priority', 'TEXT DEFAULT \'medium\'');
    await _addColumnIfNotExists(db, 'schedules', 'color', 'TEXT');

    // Add sync metadata columns
    await _addColumnIfNotExists(db, 'schedules', 'sync_status', 'TEXT DEFAULT \'pending\'');
    await _addColumnIfNotExists(db, 'schedules', 'last_synced_at', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'sync_version', 'INTEGER DEFAULT 1');
    await _addColumnIfNotExists(db, 'schedules', 'is_dirty', 'INTEGER DEFAULT 1');
    await _addColumnIfNotExists(db, 'schedules', 'conflict_data', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'sync_hash', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'retry_count', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'schedules', 'last_error', 'TEXT');
    await _addColumnIfNotExists(db, 'schedules', 'server_id', 'TEXT');
  }

  // Schedule CRUD operations
  Future<String> createSchedule(Schedule schedule) async {
    await _ensureTablesExist();
    final db = await _db.database;

    await db.insert('schedules', schedule.toMap());

    // Check for conflicts
    await _detectAndCreateConflicts(schedule);

    // Generate recurring instances if applicable
    if (schedule.isRecurring && schedule.recurrencePattern != null) {
      await _generateRecurringInstances(schedule);
    }

    debugPrint('Schedule created: ${schedule.id}');
    return schedule.id;
  }

  /// Create a new schedule with sync support
  Future<String> createScheduleWithSync(Schedule schedule) async {
    debugPrint('🔄 ScheduleService: Creating schedule with sync - ${schedule.title}');

    try {
      final scheduleId = await syncService.createScheduleWithSync(schedule);
      debugPrint('✅ ScheduleService: Schedule created with sync tracking - $scheduleId');
      return scheduleId;
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to create schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<List<Schedule>> getSchedulesByTeacher(String teacherId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  Future<List<Schedule>> getSchedulesByDateRange(
    String teacherId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: '''
        teacher_id = ? AND is_active = 1
        AND ((start_time >= ? AND start_time <= ?)
        OR (end_time >= ? AND end_time <= ?)
        OR (start_time <= ? AND end_time >= ?))
      ''',
      whereArgs: [
        teacherId,
        startDate.toIso8601String(),
        endDate.toIso8601String(),
        startDate.toIso8601String(),
        endDate.toIso8601String(),
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      ],
      orderBy: 'start_time ASC',
    );

    List<Schedule> schedules =
        maps.map((map) => Schedule.fromMap(map)).toList();

    // Add recurring instances for the date range
    schedules.addAll(await _getRecurringInstancesForDateRange(
        teacherId, startDate, endDate));

    // Sort by start time
    schedules.sort((a, b) => a.startTime.compareTo(b.startTime));

    return schedules;
  }

  Future<List<Schedule>> getSchedulesByDate(
      String teacherId, DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return getSchedulesByDateRange(teacherId, startOfDay, endOfDay);
  }

  Future<List<Schedule>> getUpcomingSchedules(String teacherId,
      {int limit = 10}) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final now = DateTime.now().toIso8601String();
    final maps = await db.query(
      'schedules',
      where:
          'teacher_id = ? AND is_active = 1 AND start_time > ? AND status = ?',
      whereArgs: [teacherId, now, ScheduleStatus.scheduled.name],
      orderBy: 'start_time ASC',
      limit: limit,
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  Future<List<Schedule>> getSchedulesByCourse(String courseId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: 'course_id = ? AND is_active = 1',
      whereArgs: [courseId],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  Future<Schedule?> getScheduleById(String scheduleId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: 'id = ?',
      whereArgs: [scheduleId],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Schedule.fromMap(maps.first);
  }

  Future<bool> updateSchedule(Schedule schedule) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final count = await db.update(
      'schedules',
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );

    if (count > 0) {
      // Recheck conflicts after update
      await _detectAndCreateConflicts(schedule);

      // Update recurring instances if applicable
      if (schedule.isRecurring && schedule.recurrencePattern != null) {
        await _updateRecurringInstances(schedule);
      }
    }

    return count > 0;
  }

  /// Update schedule with sync support
  Future<void> updateScheduleWithSync(Schedule schedule) async {
    debugPrint('🔄 ScheduleService: Updating schedule with sync - ${schedule.title}');

    try {
      await syncService.updateScheduleWithSync(schedule);
      debugPrint('✅ ScheduleService: Schedule updated with sync tracking - ${schedule.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to update schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<bool> deleteSchedule(String scheduleId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    // Delete related data first
    await db.delete('schedule_participants',
        where: 'schedule_id = ?', whereArgs: [scheduleId]);
    await db.delete('recurring_schedule_instances',
        where: 'parent_schedule_id = ?', whereArgs: [scheduleId]);
    await db.delete('schedule_conflicts',
        where: 'schedule_1_id = ? OR schedule_2_id = ?',
        whereArgs: [scheduleId, scheduleId]);

    // Soft delete the schedule
    final count = await db.update(
      'schedules',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [scheduleId],
    );

    return count > 0;
  }

  /// Delete schedule with sync support
  Future<void> deleteScheduleWithSync(String scheduleId) async {
    debugPrint('🔄 ScheduleService: Deleting schedule with sync - $scheduleId');

    try {
      await syncService.deleteScheduleWithSync(scheduleId);
      debugPrint('✅ ScheduleService: Schedule deleted with sync tracking - $scheduleId');
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to delete schedule with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Search and filtering
  Future<List<Schedule>> searchSchedules(String teacherId, String query) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: '''
        teacher_id = ? AND is_active = 1 AND (
          title LIKE ? OR
          description LIKE ? OR
          location LIKE ? OR
          course_name LIKE ? OR
          notes LIKE ?
        )
      ''',
      whereArgs: [
        teacherId,
        '%$query%',
        '%$query%',
        '%$query%',
        '%$query%',
        '%$query%',
      ],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  Future<List<Schedule>> getSchedulesByType(
      String teacherId, ScheduleType type) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: 'teacher_id = ? AND type = ? AND is_active = 1',
      whereArgs: [teacherId, type.name],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  Future<List<Schedule>> getSchedulesByStatus(
      String teacherId, ScheduleStatus status) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.query(
      'schedules',
      where: 'teacher_id = ? AND status = ? AND is_active = 1',
      whereArgs: [teacherId, status.name],
      orderBy: 'start_time ASC',
    );

    return maps.map((map) => Schedule.fromMap(map)).toList();
  }

  // Conflict detection
  Future<List<ScheduleConflict>> getScheduleConflicts(String teacherId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT sc.*, s1.title as schedule_1_title, s2.title as schedule_2_title
      FROM schedule_conflicts sc
      JOIN schedules s1 ON sc.schedule_1_id = s1.id
      JOIN schedules s2 ON sc.schedule_2_id = s2.id
      WHERE (s1.teacher_id = ? OR s2.teacher_id = ?) AND sc.resolved = 0
      ORDER BY sc.conflict_start ASC
    ''', [teacherId, teacherId]);

    return maps.map((map) {
      return ScheduleConflict(
        id: map['id'] as String,
        schedule1Id: map['schedule_1_id'] as String,
        schedule2Id: map['schedule_2_id'] as String,
        conflictStart: DateTime.parse(map['conflict_start'] as String),
        conflictEnd: DateTime.parse(map['conflict_end'] as String),
        type: ConflictType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => ConflictType.timeOverlap,
        ),
        severity: ConflictSeverity.values.firstWhere(
          (s) => s.name == map['severity'],
          orElse: () => ConflictSeverity.minor,
        ),
      );
    }).toList();
  }

  // Availability checking
  Future<List<TimeSlot>> getAvailability(
    String teacherId,
    DateTime date,
    Duration slotDuration,
  ) async {
    final startOfDay =
        DateTime(date.year, date.month, date.day, 8); // Start at 8 AM
    final endOfDay =
        DateTime(date.year, date.month, date.day, 18); // End at 6 PM

    List<TimeSlot> slots = [];
    DateTime currentTime = startOfDay;

    // Get existing schedules for the day
    final schedules = await getSchedulesByDate(teacherId, date);

    while (currentTime.add(slotDuration).isBefore(endOfDay) ||
        currentTime.add(slotDuration).isAtSameMomentAs(endOfDay)) {
      final slotEnd = currentTime.add(slotDuration);

      // Check if this slot conflicts with any existing schedule
      bool isAvailable = true;
      String? conflictReason;

      for (final schedule in schedules) {
        if (currentTime.isBefore(schedule.endTime) &&
            slotEnd.isAfter(schedule.startTime)) {
          isAvailable = false;
          conflictReason = 'Conflicts with ${schedule.title}';
          break;
        }
      }

      slots.add(TimeSlot(
        startTime: currentTime,
        endTime: slotEnd,
        isAvailable: isAvailable,
        reason: conflictReason,
      ));

      currentTime = currentTime.add(slotDuration);
    }

    return slots;
  }

  // Statistics and analytics
  Future<Map<String, dynamic>> getScheduleStats(String teacherId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    // Total schedules
    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM schedules WHERE teacher_id = ? AND is_active = 1',
      [teacherId],
    );

    // This week's schedules
    final weekResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM schedules WHERE teacher_id = ? AND is_active = 1 AND start_time >= ? AND start_time <= ?',
      [teacherId, startOfWeek.toIso8601String(), endOfWeek.toIso8601String()],
    );

    // This month's schedules
    final monthResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM schedules WHERE teacher_id = ? AND is_active = 1 AND start_time >= ? AND start_time <= ?',
      [teacherId, startOfMonth.toIso8601String(), endOfMonth.toIso8601String()],
    );

    // Upcoming schedules
    final upcomingResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM schedules WHERE teacher_id = ? AND is_active = 1 AND start_time > ? AND status = ?',
      [teacherId, now.toIso8601String(), ScheduleStatus.scheduled.name],
    );

    // Completed schedules
    final completedResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM schedules WHERE teacher_id = ? AND is_active = 1 AND status = ?',
      [teacherId, ScheduleStatus.completed.name],
    );

    // Schedule types distribution
    final typeDistribution = await db.rawQuery('''
      SELECT type, COUNT(*) as count
      FROM schedules
      WHERE teacher_id = ? AND is_active = 1
      GROUP BY type
      ORDER BY count DESC
    ''', [teacherId]);

    // Average weekly hours
    final hoursResult = await db.rawQuery('''
      SELECT
        SUM((julianday(end_time) - julianday(start_time)) * 24) as total_hours,
        COUNT(DISTINCT DATE(start_time)) as total_days
      FROM schedules
      WHERE teacher_id = ? AND is_active = 1 AND status IN (?, ?)
    ''', [
      teacherId,
      ScheduleStatus.completed.name,
      ScheduleStatus.inProgress.name
    ]);

    final totalHours = (hoursResult.first['total_hours'] as double?) ?? 0.0;
    final totalDays = (hoursResult.first['total_days'] as int?) ?? 1;
    final averageHoursPerDay = totalDays > 0 ? totalHours / totalDays : 0.0;

    return {
      'totalSchedules': totalResult.first['count'] ?? 0,
      'weekSchedules': weekResult.first['count'] ?? 0,
      'monthSchedules': monthResult.first['count'] ?? 0,
      'upcomingSchedules': upcomingResult.first['count'] ?? 0,
      'completedSchedules': completedResult.first['count'] ?? 0,
      'typeDistribution': typeDistribution,
      'averageHoursPerDay': averageHoursPerDay.toStringAsFixed(1),
      'totalHours': totalHours.toStringAsFixed(1),
    };
  }

  // Participant management
  Future<bool> addParticipant(
      String scheduleId, String participantId, String participantType) async {
    await _ensureTablesExist();
    final db = await _db.database;

    try {
      await db.insert('schedule_participants', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'schedule_id': scheduleId,
        'participant_id': participantId,
        'participant_type': participantType,
        'joined_at': DateTime.now().toIso8601String(),
        'status': 'enrolled',
      });

      // Update current participants count
      await db.rawUpdate('''
        UPDATE schedules
        SET current_participants = (
          SELECT COUNT(*) FROM schedule_participants
          WHERE schedule_id = ? AND status = 'enrolled'
        ),
        updated_at = ?
        WHERE id = ?
      ''', [scheduleId, DateTime.now().toIso8601String(), scheduleId]);

      return true;
    } catch (e) {
      debugPrint('Error adding participant: $e');
      return false;
    }
  }

  Future<bool> removeParticipant(
      String scheduleId, String participantId) async {
    await _ensureTablesExist();
    final db = await _db.database;

    final count = await db.delete(
      'schedule_participants',
      where: 'schedule_id = ? AND participant_id = ?',
      whereArgs: [scheduleId, participantId],
    );

    if (count > 0) {
      // Update current participants count
      await db.rawUpdate('''
        UPDATE schedules
        SET current_participants = (
          SELECT COUNT(*) FROM schedule_participants
          WHERE schedule_id = ? AND status = 'enrolled'
        ),
        updated_at = ?
        WHERE id = ?
      ''', [scheduleId, DateTime.now().toIso8601String(), scheduleId]);
    }

    return count > 0;
  }

  /// Get schedules with sync status information
  Future<List<Map<String, dynamic>>> getSchedulesWithSyncStatus(String teacherId) async {
    debugPrint('🔍 ScheduleService: Getting schedules with sync status for teacher $teacherId');

    try {
      final results = await syncService.getSchedulesWithSyncStatus(teacherId);
      debugPrint('✅ ScheduleService: Retrieved ${results.length} schedules with sync status');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to get schedules with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all schedules for a teacher
  Future<Map<String, SyncResult>> forceSyncTeacherSchedules(String teacherId) async {
    debugPrint('🔄 ScheduleService: Force syncing all schedules for teacher $teacherId');

    try {
      final results = await syncService.forceSyncTeacherSchedules(teacherId);
      debugPrint('✅ ScheduleService: Force sync completed with ${results.length} results');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to force sync schedules - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending schedules
  Future<Map<String, SyncResult>> syncAllPendingSchedules() async {
    debugPrint('🔄 ScheduleService: Syncing all pending schedules');

    try {
      final results = await syncService.syncAllPendingSchedules();
      debugPrint('✅ ScheduleService: Pending sync completed with ${results.length} results');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to sync pending schedules - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get sync statistics
  Future<Map<String, int>> getSyncStats() async {
    debugPrint('📊 ScheduleService: Getting sync statistics');

    try {
      final stats = await syncService.getSyncStats();
      debugPrint('✅ ScheduleService: Retrieved sync stats - $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ ScheduleService: Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Helper methods
  Future<void> _detectAndCreateConflicts(Schedule schedule) async {
    final db = await _db.database;

    // Find overlapping schedules
    final conflicts = await db.rawQuery('''
      SELECT * FROM schedules
      WHERE teacher_id = ? AND id != ? AND is_active = 1
      AND ((start_time < ? AND end_time > ?) OR
           (start_time < ? AND end_time > ?) OR
           (start_time >= ? AND end_time <= ?))
    ''', [
      schedule.teacherId,
      schedule.id,
      schedule.startTime.toIso8601String(),
      schedule.startTime.toIso8601String(),
      schedule.endTime.toIso8601String(),
      schedule.endTime.toIso8601String(),
      schedule.startTime.toIso8601String(),
      schedule.endTime.toIso8601String(),
    ]);

    for (final conflict in conflicts) {
      final conflictSchedule = Schedule.fromMap(conflict);
      final conflictStart =
          schedule.startTime.isAfter(conflictSchedule.startTime)
              ? schedule.startTime
              : conflictSchedule.startTime;
      final conflictEnd = schedule.endTime.isBefore(conflictSchedule.endTime)
          ? schedule.endTime
          : conflictSchedule.endTime;

      // Determine conflict type and severity
      ConflictType type = ConflictType.timeOverlap;
      ConflictSeverity severity = ConflictSeverity.minor;

      if (schedule.location != null &&
          conflictSchedule.location != null &&
          schedule.location == conflictSchedule.location) {
        type = ConflictType.locationConflict;
        severity = ConflictSeverity.major;
      }

      if (schedule.courseId != null &&
          conflictSchedule.courseId != null &&
          schedule.courseId == conflictSchedule.courseId) {
        severity = ConflictSeverity.critical;
      }

      // Insert conflict record
      await db.insert('schedule_conflicts', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'schedule_1_id': schedule.id,
        'schedule_2_id': conflictSchedule.id,
        'conflict_start': conflictStart.toIso8601String(),
        'conflict_end': conflictEnd.toIso8601String(),
        'type': type.name,
        'severity': severity.name,
        'resolved': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> _generateRecurringInstances(Schedule schedule) async {
    if (!schedule.isRecurring || schedule.recurrencePattern == null) return;

    final pattern = schedule.recurrencePattern!;
    final db = await _db.database;

    // Generate instances for next 6 months or until end date
    final endDate =
        pattern.endDate ?? DateTime.now().add(const Duration(days: 180));
    DateTime currentDate = schedule.startTime;
    int instanceCount = 0;

    while (currentDate.isBefore(endDate)) {
      if (pattern.occurrences != null && instanceCount >= pattern.occurrences!) {
        break;
      }

      // Skip the original schedule date
      if (currentDate != schedule.startTime) {
        final instanceStartTime = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          schedule.startTime.hour,
          schedule.startTime.minute,
        );
        final instanceEndTime = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          schedule.endTime.hour,
          schedule.endTime.minute,
        );

        await db.insert('recurring_schedule_instances', {
          'id': '${schedule.id}_${currentDate.millisecondsSinceEpoch}',
          'parent_schedule_id': schedule.id,
          'instance_date': currentDate.toIso8601String().split('T')[0],
          'start_time': instanceStartTime.toIso8601String(),
          'end_time': instanceEndTime.toIso8601String(),
          'is_cancelled': 0,
          'is_modified': 0,
          'created_at': DateTime.now().toIso8601String(),
        });

        instanceCount++;
      }

      // Calculate next occurrence based on pattern
      switch (pattern.type) {
        case RecurrenceType.daily:
          currentDate = currentDate.add(Duration(days: pattern.interval));
          break;
        case RecurrenceType.weekly:
          currentDate = currentDate.add(Duration(days: 7 * pattern.interval));
          break;
        case RecurrenceType.monthly:
          currentDate = DateTime(
            currentDate.year,
            currentDate.month + pattern.interval,
            currentDate.day,
          );
          break;
        case RecurrenceType.yearly:
          currentDate = DateTime(
            currentDate.year + pattern.interval,
            currentDate.month,
            currentDate.day,
          );
          break;
      }
    }
  }

  Future<List<Schedule>> _getRecurringInstancesForDateRange(
    String teacherId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await _db.database;

    final maps = await db.rawQuery('''
      SELECT
        rsi.*,
        s.teacher_id,
        COALESCE(rsi.modified_title, s.title) as title,
        s.description,
        s.type,
        COALESCE(rsi.modified_location, s.location) as location,
        s.course_id,
        s.course_name,
        s.is_recurring,
        s.recurrence_pattern,
        s.status,
        s.max_participants,
        s.current_participants,
        s.participant_ids,
        s.meeting_url,
        COALESCE(rsi.modified_notes, s.notes) as notes,
        s.attachments,
        s.priority,
        s.color,
        s.created_at,
        s.updated_at,
        s.is_active
      FROM recurring_schedule_instances rsi
      JOIN schedules s ON rsi.parent_schedule_id = s.id
      WHERE s.teacher_id = ? AND s.is_active = 1 AND rsi.is_cancelled = 0
      AND rsi.start_time >= ? AND rsi.start_time <= ?
      ORDER BY rsi.start_time ASC
    ''', [
      teacherId,
      startDate.toIso8601String(),
      endDate.toIso8601String(),
    ]);

    return maps.map((map) {
      // Create a schedule from the instance data
      return Schedule(
        id: map['id'] as String, // Use instance ID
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
        isRecurring: false, // Instances are not recurring themselves
        status: ScheduleStatus.values.firstWhere(
          (s) => s.name == (map['status'] as String?),
          orElse: () => ScheduleStatus.scheduled,
        ),
        maxParticipants: map['max_participants'] as int?,
        currentParticipants: (map['current_participants'] as int?) ?? 0,
        participantIds: (map['participant_ids'] as String?)
                ?.split(',')
                .where((id) => id.isNotEmpty)
                .toList() ??
            [],
        meetingUrl: map['meeting_url'] as String?,
        notes: map['notes'] as String?,
        attachments: (map['attachments'] as String?)
                ?.split(',')
                .where((att) => att.isNotEmpty)
                .toList() ??
            [],
        priority: SchedulePriority.values.firstWhere(
          (p) => p.name == (map['priority'] as String?),
          orElse: () => SchedulePriority.medium,
        ),
        color: map['color'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
        isActive: (map['is_active'] as int?) == 1,
      );
    }).toList();
  }

  Future<void> _updateRecurringInstances(Schedule schedule) async {
    if (!schedule.isRecurring) return;

    final db = await _db.database;

    // Delete existing instances
    await db.delete(
      'recurring_schedule_instances',
      where: 'parent_schedule_id = ?',
      whereArgs: [schedule.id],
    );

    // Regenerate instances
    await _generateRecurringInstances(schedule);
  }

  Future<void> _addColumnIfNotExists(
      db, String tableName, String columnName, String columnDefinition) async {
    try {
      await db.rawQuery('SELECT $columnName FROM $tableName LIMIT 1');
    } catch (e) {
      try {
        await db.execute(
            'ALTER TABLE $tableName ADD COLUMN $columnName $columnDefinition');
        debugPrint('Added column $columnName to table $tableName');
      } catch (alterError) {
        debugPrint(
            'Error adding column $columnName to table $tableName: $alterError');
      }
    }
  }

  // Sample data creation
  Future<bool> createSampleScheduleData(String teacherId) async {
    try {
      await _ensureTablesExist();

      final now = DateTime.now();
      final sampleSchedules = [
        Schedule(
          id: 'sched_1',
          teacherId: teacherId,
          title: 'Introduction to Programming',
          description: 'CS101 lecture covering basic programming concepts',
          type: ScheduleType.lecture,
          startTime: DateTime(now.year, now.month, now.day + 1, 9, 0),
          endTime: DateTime(now.year, now.month, now.day + 1, 10, 30),
          location: 'Room 101',
          courseId: 'default_course_1',
          courseName: 'Introduction to Programming',
          status: ScheduleStatus.scheduled,
          maxParticipants: 30,
          priority: SchedulePriority.high,
          color: '#2196F3',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Schedule(
          id: 'sched_2',
          teacherId: teacherId,
          title: 'Data Structures Lab',
          description: 'Hands-on lab session for data structures',
          type: ScheduleType.lab,
          startTime: DateTime(now.year, now.month, now.day + 2, 14, 0),
          endTime: DateTime(now.year, now.month, now.day + 2, 16, 0),
          location: 'Lab 3',
          courseId: 'default_course_2',
          courseName: 'Data Structures',
          status: ScheduleStatus.scheduled,
          maxParticipants: 20,
          priority: SchedulePriority.medium,
          color: '#4CAF50',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Schedule(
          id: 'sched_3',
          teacherId: teacherId,
          title: 'Office Hours',
          description: 'Weekly office hours for student consultations',
          type: ScheduleType.office_hours,
          startTime: DateTime(now.year, now.month, now.day + 3, 15, 0),
          endTime: DateTime(now.year, now.month, now.day + 3, 17, 0),
          location: 'Office 205',
          isRecurring: true,
          recurrencePattern: const RecurrencePattern(
            type: RecurrenceType.weekly,
            interval: 1,
            daysOfWeek: [3], // Wednesday
          ),
          status: ScheduleStatus.scheduled,
          maxParticipants: 5,
          priority: SchedulePriority.medium,
          color: '#FF9800',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Schedule(
          id: 'sched_4',
          teacherId: teacherId,
          title: 'Faculty Meeting',
          description: 'Monthly faculty meeting',
          type: ScheduleType.meeting,
          startTime: DateTime(now.year, now.month, now.day + 7, 10, 0),
          endTime: DateTime(now.year, now.month, now.day + 7, 12, 0),
          location: 'Conference Room A',
          status: ScheduleStatus.scheduled,
          priority: SchedulePriority.high,
          color: '#9C27B0',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Schedule(
          id: 'sched_5',
          teacherId: teacherId,
          title: 'Web Development Workshop',
          description: 'Special workshop on modern web development',
          type: ScheduleType.workshop,
          startTime: DateTime(now.year, now.month, now.day + 10, 13, 0),
          endTime: DateTime(now.year, now.month, now.day + 10, 17, 0),
          location: 'Workshop Hall',
          status: ScheduleStatus.scheduled,
          maxParticipants: 50,
          priority: SchedulePriority.medium,
          color: '#F44336',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      for (final schedule in sampleSchedules) {
        await createSchedule(schedule);
      }

      debugPrint('Sample schedule data created successfully');
      return true;
    } catch (e) {
      debugPrint('Error creating sample schedule data: $e');
      return false;
    }
  }
}
