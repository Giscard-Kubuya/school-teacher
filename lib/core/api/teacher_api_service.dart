import 'package:flutter/foundation.dart';
import '../models/teacher.dart';
import 'api_service.dart';

/// Teacher API Service for CRUD operations and sync
/// Mirrors the CourseApiService pattern exactly
class TeacherApiService {
  static final TeacherApiService _instance = TeacherApiService._internal();
  factory TeacherApiService() => _instance;
  TeacherApiService._internal();

  static TeacherApiService get instance => _instance;

  final ApiService _api = ApiService.instance;

  /// Get all teachers with optional filtering
  Future<ApiResponse<List<Teacher>>> getTeachers({
    String? university,
    String? department,
    bool? isActive,
    String? search,
    String? syncStatus,
    bool? isDirty,
    bool onlyPendingSync = false,
  }) async {
    final queryParams = <String, String>{};

    if (university != null) queryParams['university'] = university;
    if (department != null) queryParams['department'] = department;
    if (isActive != null) queryParams['is_active'] = isActive.toString();
    if (search != null) queryParams['search'] = search;

    // Add filtering parameters to only fetch data that needs syncing
    if (onlyPendingSync) {
      queryParams['sync_status'] = 'pending'; // Only fetch pending data
    } else if (syncStatus != null) {
      queryParams['sync_status'] = syncStatus;
    }

    if (isDirty != null) {
      queryParams['is_dirty'] = isDirty.toString();
    }

    final response = await _api.get('/teachers', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teachersData = data['data'] as List;
        final teachers = teachersData.map((json) => Teacher.fromMap(json)).toList();

        final filterInfo = onlyPendingSync ? ' (pending only)' :
                          syncStatus != null ? ' (sync_status: $syncStatus)' : '';
        debugPrint('📚 Fetched ${teachers.length} teachers$filterInfo');
        return ApiResponse.success(teachers);
      } catch (e) {
        debugPrint('❌ Error parsing teachers: $e');
        return ApiResponse.error('Failed to parse teachers data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teachers');
  }

  /// Get teachers by university
  Future<ApiResponse<List<Teacher>>> getTeachersByUniversity(String university) async {
    final response = await _api.get('/teachers', queryParams: {'university': university});

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teachersData = data['data'] as List;
        final teachers = teachersData.map((json) => Teacher.fromMap(json)).toList();

        debugPrint('📚 Fetched ${teachers.length} teachers for university $university');
        return ApiResponse.success(teachers);
      } catch (e) {
        debugPrint('❌ Error parsing teachers by university: $e');
        return ApiResponse.error('Failed to parse teachers data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teachers by university');
  }

  /// Get specific teacher by ID
  Future<ApiResponse<Teacher>> getTeacher(String teacherId) async {
    final response = await _api.get('/teachers/$teacherId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teacherData = data['data'] as Map<String, dynamic>;
        final teacher = Teacher.fromMap(teacherData);

        debugPrint('📚 Fetched teacher: ${teacher.fullName}');
        return ApiResponse.success(teacher);
      } catch (e) {
        debugPrint('❌ Error parsing teacher: $e');
        return ApiResponse.error('Failed to parse teacher data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher');
  }

  /// Create new teacher
  Future<ApiResponse<Teacher>> createTeacher(Teacher teacher) async {
    final response = await _api.post('/teachers', body: teacher.toApiMap());

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teacherData = data['data'] as Map<String, dynamic>;
        final createdTeacher = Teacher.fromMap(teacherData);

        debugPrint('✅ Created teacher: ${createdTeacher.fullName}');
        return ApiResponse.success(createdTeacher);
      } catch (e) {
        debugPrint('❌ Error parsing created teacher: $e');
        return ApiResponse.error('Failed to parse created teacher data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to create teacher');
  }

  /// Update existing teacher
  Future<ApiResponse<Teacher>> updateTeacher(Teacher teacher) async {
    final response = await _api.put('/teachers/${teacher.id}', body: teacher.toApiMap());

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teacherData = data['data'] as Map<String, dynamic>;
        final updatedTeacher = Teacher.fromMap(teacherData);

        debugPrint('✅ Updated teacher: ${updatedTeacher.fullName}');
        return ApiResponse.success(updatedTeacher);
      } catch (e) {
        debugPrint('❌ Error parsing updated teacher: $e');
        return ApiResponse.error('Failed to parse updated teacher data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to update teacher');
  }

  /// Delete teacher (soft delete)
  Future<ApiResponse<void>> deleteTeacher(String teacherId) async {
    final response = await _api.delete('/teachers/$teacherId');

    if (response.success) {
      debugPrint('✅ Deleted teacher: $teacherId');
      return ApiResponse.success(null);
    }

    return ApiResponse.error(response.error ?? 'Failed to delete teacher');
  }

  /// Push teacher to server for sync
  Future<ApiResponse<Teacher>> pushTeacherToServer(Teacher teacher) async {
    debugPrint('📤 Pushing teacher to server: ${teacher.fullName}');

    try {
      ApiResponse<Teacher> response;

      // In unified ID system, try update first, then create if not found
      response = await updateTeacher(teacher);

      if (!response.success && response.error?.contains('not found') == true) {
        // Teacher doesn't exist on server - create it
        response = await createTeacher(teacher);
      }

      if (response.success) {
        debugPrint('✅ Successfully pushed teacher to server: ${teacher.fullName}');
      } else {
        debugPrint('❌ Failed to push teacher to server: ${response.error}');
      }

      return response;
    } catch (e) {
      debugPrint('❌ Exception pushing teacher to server: $e');
      return ApiResponse.error('Failed to push teacher to server: $e');
    }
  }

  /// Authenticate teacher (login)
  Future<ApiResponse<Teacher>> authenticateTeacher({
    required String identifier, // username or email
    required String password,
  }) async {
    final response = await _api.post('/teachers/login', body: {
      'identifier': identifier,
      'password': password,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final teacherData = data['data'] as Map<String, dynamic>;
        final teacher = Teacher.fromMap(teacherData);

        debugPrint('✅ Teacher authenticated: ${teacher.fullName}');
        return ApiResponse.success(teacher);
      } catch (e) {
        debugPrint('❌ Error parsing authenticated teacher: $e');
        return ApiResponse.error('Failed to parse authentication data');
      }
    }

    return ApiResponse.error(response.error ?? 'Authentication failed');
  }

  /// Get teacher sync status
  Future<ApiResponse<Map<String, dynamic>>> getTeacherSyncStatus({String? university}) async {
    final queryParams = <String, String>{};
    if (university != null) queryParams['university'] = university;

    final response = await _api.get('/teachers/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Fetched teacher sync status');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing teacher sync status: $e');
        return ApiResponse.error('Failed to parse sync status data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher sync status');
  }

  /// Bulk sync teachers
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncTeachers({
    required List<String> teacherIds,
    required String operation, // mark_dirty, mark_synced, force_sync
  }) async {
    final response = await _api.post('/teachers/bulk-sync', body: {
      'teacher_ids': teacherIds,
      'operation': operation,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Bulk sync completed for ${teacherIds.length} teachers');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing bulk sync response: $e');
        return ApiResponse.error('Failed to parse bulk sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to perform bulk sync');
  }

  /// Force sync for specific teacher
  Future<ApiResponse<Map<String, dynamic>>> forceSyncTeacher(String teacherId) async {
    final response = await _api.post('/teachers/sync/$teacherId/force');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('🔄 Force sync initiated for teacher: $teacherId');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing force sync response: $e');
        return ApiResponse.error('Failed to parse force sync response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to force sync teacher');
  }

  /// Get teacher sync conflicts
  Future<ApiResponse<List<Map<String, dynamic>>>> getTeacherSyncConflicts() async {
    final response = await _api.get('/teachers/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflicts = data['data'] as List;
        final conflictMaps = conflicts.cast<Map<String, dynamic>>();

        debugPrint('⚠️ Fetched ${conflicts.length} teacher sync conflicts');
        return ApiResponse.success(conflictMaps);
      } catch (e) {
        debugPrint('❌ Error parsing teacher sync conflicts: $e');
        return ApiResponse.error('Failed to parse sync conflicts');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher sync conflicts');
  }

  /// Resolve teacher sync conflict
  Future<ApiResponse<Map<String, dynamic>>> resolveTeacherConflict({
    required String teacherId,
    required String resolution, // server_wins, client_wins, manual_merge
    Map<String, dynamic>? mergedData,
  }) async {
    final payload = <String, dynamic>{
      'resolution': resolution,
    };

    if (mergedData != null) {
      payload['merged_data'] = mergedData;
    }

    final response = await _api.post('/teachers/sync/conflicts/$teacherId/resolve', body: payload);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('✅ Teacher conflict resolved: $teacherId with $resolution');
        return ApiResponse.success(data);
      } catch (e) {
        debugPrint('❌ Error parsing conflict resolution response: $e');
        return ApiResponse.error('Failed to parse conflict resolution response');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve teacher conflict');
  }
}

/// Sync result class for teacher operations (mirrors course pattern)
class TeacherSyncResult {
  final List<Teacher> serverTeachers;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  const TeacherSyncResult({
    required this.serverTeachers,
    required this.syncedCount,
    required this.conflictsCount,
    required this.errorsCount,
  });

  bool get hasErrors => errorsCount > 0;
  bool get hasConflicts => conflictsCount > 0;
  bool get isSuccessful => errorsCount == 0 && conflictsCount == 0;

  @override
  String toString() {
    return 'TeacherSyncResult(synced: $syncedCount, conflicts: $conflictsCount, errors: $errorsCount)';
  }
}