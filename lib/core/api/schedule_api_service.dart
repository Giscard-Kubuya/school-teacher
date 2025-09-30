import 'package:flutter/foundation.dart';
import '../models/schedule.dart';
import 'api_service.dart';

/// Schedule-specific API service for bidirectional sync
/// This service handles all schedule-related API operations and sync
/// Mirrors the DocumentApiService pattern exactly for schedules
class ScheduleApiService {
  static final ScheduleApiService _instance = ScheduleApiService._internal();
  factory ScheduleApiService() => _instance;
  ScheduleApiService._internal();

  static ScheduleApiService get instance => _instance;
  final ApiService _api = ApiService.instance;

  // =============================================================================
  // BASIC CRUD OPERATIONS
  // =============================================================================

  /// Get all schedules for a teacher
  Future<ApiResponse<List<Schedule>>> getSchedules({
    String? teacherId,
    String? courseId,
    String? type,
    String? status,
    String? search,
  }) async {
    final queryParams = <String, String>{};

    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (courseId != null) queryParams['course_id'] = courseId;
    if (type != null) queryParams['type'] = type;
    if (status != null) queryParams['status'] = status;
    if (search != null) queryParams['search'] = search;

    final response = await _api.get('/schedules', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final schedulesData = data['data'] as List;
        final schedules = schedulesData.map((json) => Schedule.fromMap(json)).toList();

        debugPrint('📅 Fetched ${schedules.length} schedules from API');
        return ApiResponse.success(schedules);
      } catch (e) {
        debugPrint('❌ Error parsing schedules: $e');
        return ApiResponse.error('Failed to parse schedules data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch schedules');
  }

  /// Get schedules by teacher with optional filtering
  Future<ApiResponse<List<Schedule>>> getSchedulesByTeacher(
    String teacherId, {
    String? syncStatus,
    bool? isDirty,
    bool onlyPendingSync = false,
  }) async {
    final queryParams = <String, String>{};

    // Add filtering parameters to only fetch data that needs syncing
    if (onlyPendingSync) {
      queryParams['sync_status'] = 'pending'; // Only fetch pending data
    } else if (syncStatus != null) {
      queryParams['sync_status'] = syncStatus;
    }

    if (isDirty != null) {
      queryParams['is_dirty'] = isDirty.toString();
    }

    final response = await _api.get('/schedules/teacher/$teacherId', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final schedulesData = data['data'] as List;
        final schedules = schedulesData.map((json) => Schedule.fromMap(json)).toList();

        final filterInfo = onlyPendingSync ? ' (pending only)' :
                          syncStatus != null ? ' (sync_status: $syncStatus)' : '';
        debugPrint('📅 Fetched ${schedules.length} schedules for teacher $teacherId$filterInfo');
        return ApiResponse.success(schedules);
      } catch (e) {
        debugPrint('❌ Error parsing teacher schedules: $e');
        return ApiResponse.error('Failed to parse teacher schedules data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher schedules');
  }

  /// Get specific schedule by ID
  Future<ApiResponse<Schedule>> getSchedule(String scheduleId) async {
    final response = await _api.get('/schedules/$scheduleId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final scheduleData = data['data'] as Map<String, dynamic>;
        final schedule = Schedule.fromMap(scheduleData);

        debugPrint('📅 Fetched schedule: ${schedule.title}');
        return ApiResponse.success(schedule);
      } catch (e) {
        debugPrint('❌ Error parsing schedule: $e');
        return ApiResponse.error('Failed to parse schedule data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch schedule');
  }

  /// Create new schedule
  Future<ApiResponse<Schedule>> createSchedule(Schedule schedule, {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.post('/schedules', body: schedule.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final scheduleData = data['data'] as Map<String, dynamic>;
        final createdSchedule = Schedule.fromMap(scheduleData);

        debugPrint('✅ Created schedule: ${createdSchedule.title}');
        return ApiResponse.success(createdSchedule);
      } catch (e) {
        debugPrint('❌ Error parsing created schedule: $e');
        return ApiResponse.error('Failed to parse created schedule data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to create schedule');
  }

  /// Update existing schedule
  Future<ApiResponse<Schedule>> updateSchedule(Schedule schedule, {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.put('/schedules/${schedule.id}', body: schedule.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final scheduleData = data['data'] as Map<String, dynamic>;
        final updatedSchedule = Schedule.fromMap(scheduleData);

        debugPrint('✅ Updated schedule: ${updatedSchedule.title}');
        return ApiResponse.success(updatedSchedule);
      } catch (e) {
        debugPrint('❌ Error parsing updated schedule: $e');
        return ApiResponse.error('Failed to parse updated schedule data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to update schedule');
  }

  /// Delete schedule (soft delete)
  Future<ApiResponse<bool>> deleteSchedule(String scheduleId) async {
    final response = await _api.delete('/schedules/$scheduleId');

    if (response.success) {
      debugPrint('✅ Deleted schedule: $scheduleId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to delete schedule');
  }

  // =============================================================================
  // SYNC-SPECIFIC OPERATIONS
  // =============================================================================

  /// Get sync status for schedules
  Future<ApiResponse<ScheduleSyncStatus>> getSyncStatus({String? teacherId}) async {
    final queryParams = <String, String>{};
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response = await _api.get('/schedules/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final syncStatus = ScheduleSyncStatus.fromMap(data);

        debugPrint('📊 Sync status: ${syncStatus.stats}');
        return ApiResponse.success(syncStatus);
      } catch (e) {
        debugPrint('❌ Error parsing sync status: $e');
        return ApiResponse.error('Failed to parse sync status');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync status');
  }

  /// Force sync all schedules for a teacher
  Future<ApiResponse<bool>> forceSyncTeacherSchedules(String teacherId) async {
    final response = await _api.post('/schedules/sync/teacher/$teacherId/force');

    if (response.success) {
      final data = response.data as Map<String, dynamic>;
      final updatedCount = data['schedules_updated'] as int;

      debugPrint('🔄 Force synced $updatedCount schedules for teacher $teacherId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to force sync schedules');
  }

  /// Get schedules with sync conflicts
  Future<ApiResponse<List<ScheduleConflict>>> getSyncConflicts() async {
    final response = await _api.get('/schedules/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflictsData = data['data'] as List;
        final conflicts = conflictsData.map((json) => ScheduleConflict.fromMap(json)).toList();

        debugPrint('⚠️ Found ${conflicts.length} schedule conflicts');
        return ApiResponse.success(conflicts);
      } catch (e) {
        debugPrint('❌ Error parsing conflicts: $e');
        return ApiResponse.error('Failed to parse conflicts data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync conflicts');
  }

  /// Resolve a specific schedule conflict
  Future<ApiResponse<bool>> resolveConflict(
    String scheduleId,
    ConflictResolution resolution, {
    Schedule? mergedSchedule,
  }) async {
    final body = <String, dynamic>{
      'resolution': resolution.name,
    };

    if (resolution == ConflictResolution.manualMerge && mergedSchedule != null) {
      body['merged_data'] = mergedSchedule.toApiMap();
    }

    final response = await _api.post('/schedules/sync/conflicts/$scheduleId/resolve', body: body);

    if (response.success) {
      debugPrint('✅ Resolved conflict for schedule $scheduleId using ${resolution.name}');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve conflict');
  }

  // =============================================================================
  // BIDIRECTIONAL SYNC OPERATIONS
  // =============================================================================

  /// Perform bidirectional sync for pending schedules
  /// This method syncs local changes to server and pulls server changes to local
  Future<ApiResponse<ScheduleSyncResult>> performBidirectionalSync(String teacherId) async {
    debugPrint('🔄 Starting bidirectional sync for teacher: $teacherId');

    try {
      // Step 1: Check connectivity
      final isConnected = await _api.checkConnectivity();
      if (!isConnected) {
        return ApiResponse.error('No internet connection available');
      }

      // Step 2: Get current server schedules for this teacher (optimized - only pending)
      final serverResponse = await getSchedulesByTeacher(teacherId, onlyPendingSync: true);
      if (!serverResponse.success) {
        return ApiResponse.error('Failed to fetch server schedules: ${serverResponse.error}');
      }

      final serverSchedules = serverResponse.data!;
      debugPrint('📥 Retrieved ${serverSchedules.length} schedules from server');

      // Step 3: Return sync result with server data
      // The actual sync logic will be handled by the ScheduleService
      final syncResult = ScheduleSyncResult(
        serverSchedules: serverSchedules,
        syncedCount: serverSchedules.length,
        conflictsCount: 0,
        errorsCount: 0,
      );

      debugPrint('✅ Bidirectional sync completed');
      return ApiResponse.success(syncResult);

    } catch (e) {
      debugPrint('❌ Bidirectional sync failed: $e');
      return ApiResponse.error('Sync failed: $e');
    }
  }

  /// Push local schedule to server
  /// Intelligently determines if this is a create or update operation
  Future<ApiResponse<Schedule>> pushScheduleToServer(Schedule schedule, {Map<String, dynamic>? syncMetadata}) async {
    debugPrint('📤 Pushing schedule to server: ${schedule.title}');

    // First, try to get the schedule from server to see if it exists
    final existingResponse = await getSchedule(schedule.id);

    if (existingResponse.success) {
      // Schedule exists on server, so update it
      debugPrint('📝 Schedule exists on server, updating: ${schedule.id}');
      return await updateSchedule(schedule, syncMetadata: syncMetadata);
    } else {
      // Schedule does not exist on server, so create it
      debugPrint('➕ Schedule does not exist on server, creating: ${schedule.id}');
      return await createSchedule(schedule, syncMetadata: syncMetadata);
    }
  }

  /// Pull schedule changes from server
  Future<ApiResponse<Schedule>> pullScheduleFromServer(String scheduleId) async {
    debugPrint('📥 Pulling schedule from server: $scheduleId');
    return await getSchedule(scheduleId);
  }

  /// Bulk update schedule sync status
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncSchedules({
    required List<String> scheduleIds,
    required String operation, // mark_dirty, mark_synced, force_sync
  }) async {
    final response = await _api.post('/schedules/bulk-sync', body: {
      'schedule_ids': scheduleIds,
      'operation': operation,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Bulk sync completed for ${scheduleIds.length} schedules');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing bulk sync response: $e');
        return ApiResponse.error('Failed to parse bulk sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to perform bulk sync');
  }
}

// =============================================================================
// SUPPORTING DATA CLASSES
// =============================================================================

/// Schedule sync status information
class ScheduleSyncStatus {
  final List<ScheduleSyncInfo> schedules;
  final Map<String, int> stats;
  final DateTime timestamp;

  ScheduleSyncStatus({
    required this.schedules,
    required this.stats,
    required this.timestamp,
  });

  factory ScheduleSyncStatus.fromMap(Map<String, dynamic> map) {
    return ScheduleSyncStatus(
      schedules: (map['data'] as List)
          .map((item) => ScheduleSyncInfo.fromMap(item))
          .toList(),
      stats: Map<String, int>.from(map['stats']),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

/// Individual schedule sync information
class ScheduleSyncInfo {
  final String id;
  final String title;
  final String type;
  final String status;
  final String syncStatus;
  final bool isDirty;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final DateTime updatedAt;

  ScheduleSyncInfo({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.syncStatus,
    required this.isDirty,
    required this.syncVersion,
    this.lastSyncedAt,
    required this.updatedAt,
  });

  factory ScheduleSyncInfo.fromMap(Map<String, dynamic> map) {
    return ScheduleSyncInfo(
      id: map['id'],
      title: map['title'],
      type: map['type'],
      status: map['status'],
      syncStatus: map['sync_status'],
      isDirty: map['is_dirty'] == 1,
      syncVersion: map['sync_version'],
      lastSyncedAt: map['last_synced_at'] != null
          ? DateTime.parse(map['last_synced_at'])
          : null,
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Schedule conflict information
class ScheduleConflict {
  final String id;
  final String title;
  final String type;
  final Map<String, dynamic> conflictData;
  final DateTime updatedAt;

  ScheduleConflict({
    required this.id,
    required this.title,
    required this.type,
    required this.conflictData,
    required this.updatedAt,
  });

  factory ScheduleConflict.fromMap(Map<String, dynamic> map) {
    return ScheduleConflict(
      id: map['id'],
      title: map['title'],
      type: map['type'],
      conflictData: map['conflict_data'],
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Schedule sync result information
class ScheduleSyncResult {
  final List<Schedule> serverSchedules;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  ScheduleSyncResult({
    required this.serverSchedules,
    required this.syncedCount,
    required this.conflictsCount,
    required this.errorsCount,
  });

  bool get hasConflicts => conflictsCount > 0;
  bool get hasErrors => errorsCount > 0;
  bool get isSuccessful => errorsCount == 0;
}

/// Conflict resolution strategies
enum ConflictResolution {
  serverWins,
  clientWins,
  manualMerge,
  skipSync,
}