import 'package:flutter/foundation.dart';
import '../models/assignment.dart';
import 'api_service.dart';

/// Assignment-specific API service for bidirectional sync
/// This service handles all assignment-related API operations and sync
/// Mirrors the CourseApiService and DocumentApiService pattern exactly for assignments
class AssignmentApiService {
  static final AssignmentApiService _instance = AssignmentApiService._internal();
  factory AssignmentApiService() => _instance;
  AssignmentApiService._internal();

  static AssignmentApiService get instance => _instance;
  final ApiService _api = ApiService.instance;

  // =============================================================================
  // BASIC CRUD OPERATIONS
  // =============================================================================

  /// Get all assignments with filtering
  Future<ApiResponse<List<Assignment>>> getAssignments({
    String? teacherId,
    String? courseId,
    String? type,
    String? status,
    String? priority,
    String? search,
  }) async {
    final queryParams = <String, String>{};

    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (courseId != null) queryParams['course_id'] = courseId;
    if (type != null) queryParams['type'] = type;
    if (status != null) queryParams['status'] = status;
    if (priority != null) queryParams['priority'] = priority;
    if (search != null) queryParams['search'] = search;

    final response = await _api.get('/assignments', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentsData = data['data'] as List;
        final assignments = assignmentsData.map((json) => Assignment.fromMap(json)).toList();

        debugPrint('📋 Fetched ${assignments.length} assignments from API');
        return ApiResponse.success(assignments);
      } catch (e) {
        debugPrint('❌ Error parsing assignments: $e');
        return ApiResponse.error('Failed to parse assignments data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch assignments');
  }

  /// Get assignments by teacher with optional filtering
  Future<ApiResponse<List<Assignment>>> getAssignmentsByTeacher(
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

    final response = await _api.get('/assignments/teacher/$teacherId', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentsData = data['data'] as List;
        final assignments = assignmentsData.map((json) => Assignment.fromMap(json)).toList();

        final filterInfo = onlyPendingSync ? ' (pending only)' :
                          syncStatus != null ? ' (sync_status: $syncStatus)' : '';
        debugPrint('📋 Fetched ${assignments.length} assignments for teacher $teacherId$filterInfo');
        return ApiResponse.success(assignments);
      } catch (e) {
        debugPrint('❌ Error parsing teacher assignments: $e');
        return ApiResponse.error('Failed to parse teacher assignments data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher assignments');
  }

  /// Get assignments by course
  Future<ApiResponse<List<Assignment>>> getAssignmentsByCourse(
    String courseId, {
    String? syncStatus,
    bool? isDirty,
  }) async {
    final queryParams = <String, String>{
      'course_id': courseId,
    };

    if (syncStatus != null) queryParams['sync_status'] = syncStatus;
    if (isDirty != null) queryParams['is_dirty'] = isDirty.toString();

    final response = await _api.get('/assignments', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentsData = data['data'] as List;
        final assignments = assignmentsData.map((json) => Assignment.fromMap(json)).toList();

        debugPrint('📋 Fetched ${assignments.length} assignments for course $courseId');
        return ApiResponse.success(assignments);
      } catch (e) {
        debugPrint('❌ Error parsing course assignments: $e');
        return ApiResponse.error('Failed to parse course assignments data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch course assignments');
  }

  /// Get specific assignment by ID
  Future<ApiResponse<Assignment>> getAssignment(String assignmentId) async {
    final response = await _api.get('/assignments/$assignmentId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentData = data['data'] as Map<String, dynamic>;
        final assignment = Assignment.fromMap(assignmentData);

        debugPrint('📋 Fetched assignment: ${assignment.title}');
        return ApiResponse.success(assignment);
      } catch (e) {
        debugPrint('❌ Error parsing assignment: $e');
        return ApiResponse.error('Failed to parse assignment data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch assignment');
  }

  /// Create new assignment
  Future<ApiResponse<Assignment>> createAssignment(Assignment assignment, {Map<String, dynamic>? syncMetadata}) async {
    // Don't send sync metadata in the body - server manages it
    final Map<String, dynamic> body = assignment.toApiMap();
    // Remove sync metadata fields that cause validation issues
    body.remove('sync_status');
    body.remove('last_synced_at');
    body.remove('sync_version');
    body.remove('is_dirty');
    body.remove('conflict_data');
    body.remove('sync_hash');
    body.remove('retry_count');
    body.remove('last_error');

    final response = await _api.post('/assignments', body: body);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentData = data['data'] as Map<String, dynamic>;
        final createdAssignment = Assignment.fromMap(assignmentData);

        debugPrint('✅ Created assignment: ${createdAssignment.title}');
        return ApiResponse.success(createdAssignment);
      } catch (e) {
        debugPrint('❌ Error parsing created assignment: $e');
        return ApiResponse.error('Failed to parse created assignment data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to create assignment');
  }

  /// Update existing assignment
  Future<ApiResponse<Assignment>> updateAssignment(Assignment assignment, {Map<String, dynamic>? syncMetadata}) async {
    // Don't send sync metadata in the body - server manages it
    final Map<String, dynamic> body = assignment.toApiMap();
    // Remove sync metadata fields that cause validation issues
    body.remove('sync_status');
    body.remove('last_synced_at');
    body.remove('sync_version');
    body.remove('is_dirty');
    body.remove('conflict_data');
    body.remove('sync_hash');
    body.remove('retry_count');
    body.remove('last_error');

    final response = await _api.put('/assignments/${assignment.id}', body: body);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final assignmentData = data['data'] as Map<String, dynamic>;
        final updatedAssignment = Assignment.fromMap(assignmentData);

        debugPrint('✅ Updated assignment: ${updatedAssignment.title}');
        return ApiResponse.success(updatedAssignment);
      } catch (e) {
        debugPrint('❌ Error parsing updated assignment: $e');
        return ApiResponse.error('Failed to parse updated assignment data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to update assignment');
  }

  /// Delete assignment (soft delete)
  Future<ApiResponse<void>> deleteAssignment(String assignmentId) async {
    final response = await _api.delete('/assignments/$assignmentId');

    if (response.success) {
      debugPrint('✅ Deleted assignment: $assignmentId');
      return ApiResponse.success(null);
    }

    return ApiResponse.error(response.error ?? 'Failed to delete assignment');
  }

  // =============================================================================
  // SYNC OPERATIONS
  // =============================================================================

  /// Push assignment to server for sync (create or update)
  Future<ApiResponse<Assignment>> pushAssignmentToServer(Assignment assignment, {Map<String, dynamic>? syncMetadata}) async {
    debugPrint('📤 Pushing assignment to server: ${assignment.title}');

    try {
      // Try to update first (assignment might already exist)
      final updateResponse = await updateAssignment(assignment, syncMetadata: syncMetadata);

      if (updateResponse.success) {
        return updateResponse;
      }

      // If update fails with 404, create new assignment
      if (updateResponse.error?.contains('not found') == true ||
          updateResponse.statusCode == 404) {
        debugPrint('📤 Assignment not found on server, creating new: ${assignment.title}');
        return await createAssignment(assignment, syncMetadata: syncMetadata);
      }

      // Other errors
      return updateResponse;
    } catch (e) {
      debugPrint('❌ Error pushing assignment to server: $e');
      return ApiResponse.error('Failed to push assignment: $e');
    }
  }

  /// Get sync status for assignments
  Future<ApiResponse<Map<String, dynamic>>> getSyncStatus({String? teacherId}) async {
    final queryParams = <String, String>{};
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response = await _api.get('/assignments/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Fetched assignment sync status');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing sync status: $e');
        return ApiResponse.error('Failed to parse sync status');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch sync status');
  }

  /// Bulk sync assignments
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncAssignments({
    required List<String> assignmentIds,
    required String operation,
  }) async {
    final body = {
      'assignment_ids': assignmentIds,
      'operation': operation,
    };

    final response = await _api.post('/assignments/bulk-sync', body: body);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('✅ Bulk sync completed for ${assignmentIds.length} assignments');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing bulk sync response: $e');
        return ApiResponse.error('Failed to parse bulk sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to bulk sync assignments');
  }

  /// Force sync for teacher's assignments
  Future<ApiResponse<Map<String, dynamic>>> forceSyncTeacherAssignments(String teacherId) async {
    final response = await _api.post('/assignments/sync/teacher/$teacherId/force');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('✅ Force sync initiated for teacher $teacherId assignments');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing force sync response: $e');
        return ApiResponse.error('Failed to parse force sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to force sync teacher assignments');
  }

  /// Get sync conflicts
  Future<ApiResponse<List<Map<String, dynamic>>>> getSyncConflicts() async {
    final response = await _api.get('/assignments/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflicts = data['data'] as List;
        final conflictMaps = conflicts.cast<Map<String, dynamic>>();

        debugPrint('⚠️ Found ${conflictMaps.length} assignment sync conflicts');
        return ApiResponse.success(conflictMaps);
      } catch (e) {
        debugPrint('❌ Error parsing sync conflicts: $e');
        return ApiResponse.error('Failed to parse sync conflicts');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch sync conflicts');
  }

  /// Resolve sync conflict
  Future<ApiResponse<Map<String, dynamic>>> resolveConflict(
    String assignmentId, {
    required String resolution,
    Map<String, dynamic>? mergedData,
  }) async {
    final body = <String, dynamic>{
      'resolution': resolution,
    };

    if (mergedData != null) {
      body['merged_data'] = mergedData;
    }

    final response = await _api.post('/assignments/sync/conflicts/$assignmentId/resolve', body: body);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('✅ Conflict resolved for assignment $assignmentId');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing conflict resolution response: $e');
        return ApiResponse.error('Failed to parse conflict resolution response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve conflict');
  }
}

/// Extension to add API mapping support to Assignment model
extension AssignmentApiExtension on Assignment {
  /// Convert assignment to API-friendly map with optional sync metadata
  Map<String, dynamic> toApiMap({Map<String, dynamic>? syncMetadata}) {
    final map = toMap();

    // Add sync metadata if provided
    if (syncMetadata != null) {
      map.addAll(syncMetadata);
    }

    return map;
  }
}