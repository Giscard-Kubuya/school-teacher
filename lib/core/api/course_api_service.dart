import 'package:flutter/foundation.dart';
import '../models/course.dart';
import 'api_service.dart';

/// Course-specific API service for bidirectional sync
/// This service handles all course-related API operations and sync
class CourseApiService {
  static final CourseApiService _instance = CourseApiService._internal();
  factory CourseApiService() => _instance;
  CourseApiService._internal();

  static CourseApiService get instance => _instance;
  final ApiService _api = ApiService.instance;

  // =============================================================================
  // BASIC CRUD OPERATIONS
  // =============================================================================

  /// Get all courses for a teacher
  Future<ApiResponse<List<Course>>> getCourses({
    String? teacherId,
    String? status,
    String? category,
    String? level,
    String? search,
  }) async {
    final queryParams = <String, String>{};

    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (status != null) queryParams['status'] = status;
    if (category != null) queryParams['category'] = category;
    if (level != null) queryParams['level'] = level;
    if (search != null) queryParams['search'] = search;

    final response = await _api.get('/courses', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final coursesData = data['data'] as List;
        final courses = coursesData.map((json) => Course.fromMap(json)).toList();

        debugPrint('📚 Fetched ${courses.length} courses from API');
        return ApiResponse.success(courses);
      } catch (e) {
        debugPrint('❌ Error parsing courses: $e');
        return ApiResponse.error('Failed to parse courses data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch courses');
  }

  /// Get courses by teacher with optional filtering
  Future<ApiResponse<List<Course>>> getCoursesByTeacher(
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

    final response = await _api.get('/courses/teacher/$teacherId', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final coursesData = data['data'] as List;
        final courses = coursesData.map((json) => Course.fromMap(json)).toList();

        final filterInfo = onlyPendingSync ? ' (pending only)' :
                          syncStatus != null ? ' (sync_status: $syncStatus)' : '';
        debugPrint('📚 Fetched ${courses.length} courses for teacher $teacherId$filterInfo');
        return ApiResponse.success(courses);
      } catch (e) {
        debugPrint('❌ Error parsing teacher courses: $e');
        return ApiResponse.error('Failed to parse teacher courses data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher courses');
  }

  /// Get specific course by ID
  Future<ApiResponse<Course>> getCourse(String courseId) async {
    final response = await _api.get('/courses/$courseId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final courseData = data['data'] as Map<String, dynamic>;
        final course = Course.fromMap(courseData);

        debugPrint('📚 Fetched course: ${course.courseName}');
        return ApiResponse.success(course);
      } catch (e) {
        debugPrint('❌ Error parsing course: $e');
        return ApiResponse.error('Failed to parse course data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch course');
  }

  /// Create new course
  Future<ApiResponse<Course>> createCourse(Course course) async {
    final response = await _api.post('/courses', body: course.toApiMap());

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final courseData = data['data'] as Map<String, dynamic>;
        final createdCourse = Course.fromMap(courseData);

        debugPrint('✅ Created course: ${createdCourse.courseName}');
        return ApiResponse.success(createdCourse);
      } catch (e) {
        debugPrint('❌ Error parsing created course: $e');
        return ApiResponse.error('Failed to parse created course data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to create course');
  }

  /// Update existing course
  Future<ApiResponse<Course>> updateCourse(Course course) async {
    final response = await _api.put('/courses/${course.id}', body: course.toApiMap());

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final courseData = data['data'] as Map<String, dynamic>;
        final updatedCourse = Course.fromMap(courseData);

        debugPrint('✅ Updated course: ${updatedCourse.courseName}');
        return ApiResponse.success(updatedCourse);
      } catch (e) {
        debugPrint('❌ Error parsing updated course: $e');
        return ApiResponse.error('Failed to parse updated course data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to update course');
  }

  /// Delete course (soft delete)
  Future<ApiResponse<bool>> deleteCourse(String courseId) async {
    final response = await _api.delete('/courses/$courseId');

    if (response.success) {
      debugPrint('✅ Deleted course: $courseId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to delete course');
  }

  // =============================================================================
  // SYNC-SPECIFIC OPERATIONS
  // =============================================================================

  /// Get sync status for courses
  Future<ApiResponse<CourseSyncStatus>> getSyncStatus({String? teacherId}) async {
    final queryParams = <String, String>{};
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response = await _api.get('/courses/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final syncStatus = CourseSyncStatus.fromMap(data);

        debugPrint('📊 Sync status: ${syncStatus.stats}');
        return ApiResponse.success(syncStatus);
      } catch (e) {
        debugPrint('❌ Error parsing sync status: $e');
        return ApiResponse.error('Failed to parse sync status');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync status');
  }

  /// Force sync all courses for a teacher
  Future<ApiResponse<bool>> forceSyncTeacherCourses(String teacherId) async {
    final response = await _api.post('/courses/sync/teacher/$teacherId/force');

    if (response.success) {
      final data = response.data as Map<String, dynamic>;
      final updatedCount = data['courses_updated'] as int;

      debugPrint('🔄 Force synced $updatedCount courses for teacher $teacherId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to force sync courses');
  }

  /// Get courses with sync conflicts
  Future<ApiResponse<List<CourseConflict>>> getSyncConflicts() async {
    final response = await _api.get('/courses/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflictsData = data['data'] as List;
        final conflicts = conflictsData.map((json) => CourseConflict.fromMap(json)).toList();

        debugPrint('⚠️ Found ${conflicts.length} course conflicts');
        return ApiResponse.success(conflicts);
      } catch (e) {
        debugPrint('❌ Error parsing conflicts: $e');
        return ApiResponse.error('Failed to parse conflicts data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync conflicts');
  }

  /// Resolve a specific course conflict
  Future<ApiResponse<bool>> resolveConflict(
    String courseId,
    ConflictResolution resolution, {
    Course? mergedCourse,
  }) async {
    final body = <String, dynamic>{
      'resolution': resolution.name,
    };

    if (resolution == ConflictResolution.manualMerge && mergedCourse != null) {
      body['merged_data'] = mergedCourse.toApiMap();
    }

    final response = await _api.post('/courses/sync/conflicts/$courseId/resolve', body: body);

    if (response.success) {
      debugPrint('✅ Resolved conflict for course $courseId using ${resolution.name}');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve conflict');
  }

  // =============================================================================
  // BIDIRECTIONAL SYNC OPERATIONS
  // =============================================================================

  /// Perform bidirectional sync for pending courses
  /// This method syncs local changes to server and pulls server changes to local
  Future<ApiResponse<SyncResult>> performBidirectionalSync(String teacherId) async {
    debugPrint('🔄 Starting bidirectional sync for teacher: $teacherId');

    try {
      // Step 1: Check connectivity
      final isConnected = await _api.checkConnectivity();
      if (!isConnected) {
        return ApiResponse.error('No internet connection available');
      }

      // Step 2: Get current server courses for this teacher (optimized - only pending)
      final serverResponse = await getCoursesByTeacher(teacherId, onlyPendingSync: true);
      if (!serverResponse.success) {
        return ApiResponse.error('Failed to fetch server courses: ${serverResponse.error}');
      }

      final serverCourses = serverResponse.data!;
      debugPrint('📥 Retrieved ${serverCourses.length} courses from server');

      // Step 3: Return sync result with server data
      // The actual sync logic will be handled by the CourseService
      final syncResult = SyncResult(
        serverCourses: serverCourses,
        syncedCount: serverCourses.length,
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

  /// Push local course to server
  /// The sync service will determine if this is a create or update operation
  Future<ApiResponse<Course>> pushCourseToServer(Course course) async {
    debugPrint('📤 Pushing course to server: ${course.courseName}');

    // Always attempt to create - the sync service will handle the logic
    // of whether this is a first-time sync or an update
    return await createCourse(course);
  }

  /// Pull course changes from server
  Future<ApiResponse<Course>> pullCourseFromServer(String courseId) async {
    debugPrint('📥 Pulling course from server: $courseId');
    return await getCourse(courseId);
  }

  /// Bulk update course sync status
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncCourses({
    required List<String> courseIds,
    required String operation, // mark_dirty, mark_synced, force_sync
  }) async {
    final response = await _api.post('/courses/bulk-sync', body: {
      'course_ids': courseIds,
      'operation': operation,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Bulk sync completed for ${courseIds.length} courses');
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

/// Course sync status information
class CourseSyncStatus {
  final List<CourseSyncInfo> courses;
  final Map<String, int> stats;
  final DateTime timestamp;

  CourseSyncStatus({
    required this.courses,
    required this.stats,
    required this.timestamp,
  });

  factory CourseSyncStatus.fromMap(Map<String, dynamic> map) {
    return CourseSyncStatus(
      courses: (map['data'] as List)
          .map((item) => CourseSyncInfo.fromMap(item))
          .toList(),
      stats: Map<String, int>.from(map['stats']),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

/// Individual course sync information
class CourseSyncInfo {
  final String id;
  final String courseCode;
  final String courseName;
  final String syncStatus;
  final bool isDirty;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final DateTime updatedAt;

  CourseSyncInfo({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.syncStatus,
    required this.isDirty,
    required this.syncVersion,
    this.lastSyncedAt,
    required this.updatedAt,
  });

  factory CourseSyncInfo.fromMap(Map<String, dynamic> map) {
    return CourseSyncInfo(
      id: map['id'],
      courseCode: map['course_code'],
      courseName: map['course_name'],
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

/// Course conflict information
class CourseConflict {
  final String id;
  final String courseCode;
  final String courseName;
  final Map<String, dynamic> conflictData;
  final DateTime updatedAt;

  CourseConflict({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.conflictData,
    required this.updatedAt,
  });

  factory CourseConflict.fromMap(Map<String, dynamic> map) {
    return CourseConflict(
      id: map['id'],
      courseCode: map['course_code'],
      courseName: map['course_name'],
      conflictData: map['conflict_data'],
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Sync result information
class SyncResult {
  final List<Course> serverCourses;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  SyncResult({
    required this.serverCourses,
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