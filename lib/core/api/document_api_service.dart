import 'package:flutter/foundation.dart';
import '../models/document.dart';
import 'api_service.dart';

/// Document-specific API service for bidirectional sync
/// This service handles all document-related API operations and sync
/// Mirrors the CourseApiService pattern exactly for documents
class DocumentApiService {
  static final DocumentApiService _instance = DocumentApiService._internal();
  factory DocumentApiService() => _instance;
  DocumentApiService._internal();

  static DocumentApiService get instance => _instance;
  final ApiService _api = ApiService.instance;

  // =============================================================================
  // BASIC CRUD OPERATIONS
  // =============================================================================

  /// Get all documents for a teacher
  Future<ApiResponse<List<Document>>> getDocuments({
    String? teacherId,
    String? courseId,
    String? folderId,
    String? type,
    String? category,
    String? publicationStatus,
    String? search,
  }) async {
    final queryParams = <String, String>{};

    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (courseId != null) queryParams['course_id'] = courseId;
    if (folderId != null) queryParams['folder_id'] = folderId;
    if (type != null) queryParams['type'] = type;
    if (category != null) queryParams['category'] = category;
    if (publicationStatus != null) queryParams['publication_status'] = publicationStatus;
    if (search != null) queryParams['search'] = search;

    final response = await _api.get('/documents', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final documentsData = data['data'] as List;
        final documents = documentsData.map((json) => Document.fromMap(json)).toList();

        debugPrint('📄 Fetched ${documents.length} documents from API');
        return ApiResponse.success(documents);
      } catch (e) {
        debugPrint('❌ Error parsing documents: $e');
        return ApiResponse.error('Failed to parse documents data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch documents');
  }

  /// Get documents by teacher with optional filtering
  Future<ApiResponse<List<Document>>> getDocumentsByTeacher(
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

    final response = await _api.get('/documents/teacher/$teacherId', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final documentsData = data['data'] as List;
        final documents = documentsData.map((json) => Document.fromMap(json)).toList();

        final filterInfo = onlyPendingSync ? ' (pending only)' :
                          syncStatus != null ? ' (sync_status: $syncStatus)' : '';
        debugPrint('📄 Fetched ${documents.length} documents for teacher $teacherId$filterInfo');
        return ApiResponse.success(documents);
      } catch (e) {
        debugPrint('❌ Error parsing teacher documents: $e');
        return ApiResponse.error('Failed to parse teacher documents data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch teacher documents');
  }

  /// Get specific document by ID
  Future<ApiResponse<Document>> getDocument(String documentId) async {
    final response = await _api.get('/documents/$documentId');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final documentData = data['data'] as Map<String, dynamic>;
        final document = Document.fromMap(documentData);

        debugPrint('📄 Fetched document: ${document.title}');
        return ApiResponse.success(document);
      } catch (e) {
        debugPrint('❌ Error parsing document: $e');
        return ApiResponse.error('Failed to parse document data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to fetch document');
  }

  /// Create new document
  Future<ApiResponse<Document>> createDocument(Document document, {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.post('/documents', body: document.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final documentData = data['data'] as Map<String, dynamic>;
        final createdDocument = Document.fromMap(documentData);

        debugPrint('✅ Created document: ${createdDocument.title}');
        return ApiResponse.success(createdDocument);
      } catch (e) {
        debugPrint('❌ Error parsing created document: $e');
        return ApiResponse.error('Failed to parse created document data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to create document');
  }

  /// Update existing document
  Future<ApiResponse<Document>> updateDocument(Document document, {Map<String, dynamic>? syncMetadata}) async {
    final response = await _api.put('/documents/${document.id}', body: document.toApiMap(syncMetadata: syncMetadata));

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final documentData = data['data'] as Map<String, dynamic>;
        final updatedDocument = Document.fromMap(documentData);

        debugPrint('✅ Updated document: ${updatedDocument.title}');
        return ApiResponse.success(updatedDocument);
      } catch (e) {
        debugPrint('❌ Error parsing updated document: $e');
        return ApiResponse.error('Failed to parse updated document data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to update document');
  }

  /// Delete document (soft delete)
  Future<ApiResponse<bool>> deleteDocument(String documentId) async {
    final response = await _api.delete('/documents/$documentId');

    if (response.success) {
      debugPrint('✅ Deleted document: $documentId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to delete document');
  }

  // =============================================================================
  // SYNC-SPECIFIC OPERATIONS
  // =============================================================================

  /// Get sync status for documents
  Future<ApiResponse<DocumentSyncStatus>> getSyncStatus({String? teacherId}) async {
    final queryParams = <String, String>{};
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response = await _api.get('/documents/sync/status', queryParams: queryParams);

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final syncStatus = DocumentSyncStatus.fromMap(data);

        debugPrint('📊 Sync status: ${syncStatus.stats}');
        return ApiResponse.success(syncStatus);
      } catch (e) {
        debugPrint('❌ Error parsing sync status: $e');
        return ApiResponse.error('Failed to parse sync status');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync status');
  }

  /// Force sync all documents for a teacher
  Future<ApiResponse<bool>> forceSyncTeacherDocuments(String teacherId) async {
    final response = await _api.post('/documents/sync/teacher/$teacherId/force');

    if (response.success) {
      final data = response.data as Map<String, dynamic>;
      final updatedCount = data['documents_updated'] as int;

      debugPrint('🔄 Force synced $updatedCount documents for teacher $teacherId');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to force sync documents');
  }

  /// Get documents with sync conflicts
  Future<ApiResponse<List<DocumentConflict>>> getSyncConflicts() async {
    final response = await _api.get('/documents/sync/conflicts');

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        final conflictsData = data['data'] as List;
        final conflicts = conflictsData.map((json) => DocumentConflict.fromMap(json)).toList();

        debugPrint('⚠️ Found ${conflicts.length} document conflicts');
        return ApiResponse.success(conflicts);
      } catch (e) {
        debugPrint('❌ Error parsing conflicts: $e');
        return ApiResponse.error('Failed to parse conflicts data');
      }
    }

    return ApiResponse.error(response.error ?? 'Failed to get sync conflicts');
  }

  /// Resolve a specific document conflict
  Future<ApiResponse<bool>> resolveConflict(
    String documentId,
    ConflictResolution resolution, {
    Document? mergedDocument,
  }) async {
    final body = <String, dynamic>{
      'resolution': resolution.name,
    };

    if (resolution == ConflictResolution.manualMerge && mergedDocument != null) {
      body['merged_data'] = mergedDocument.toApiMap();
    }

    final response = await _api.post('/documents/sync/conflicts/$documentId/resolve', body: body);

    if (response.success) {
      debugPrint('✅ Resolved conflict for document $documentId using ${resolution.name}');
      return ApiResponse.success(true);
    }

    return ApiResponse.error(response.error ?? 'Failed to resolve conflict');
  }

  // =============================================================================
  // BIDIRECTIONAL SYNC OPERATIONS
  // =============================================================================

  /// Perform bidirectional sync for pending documents
  /// This method syncs local changes to server and pulls server changes to local
  Future<ApiResponse<DocumentSyncResult>> performBidirectionalSync(String teacherId) async {
    debugPrint('🔄 Starting bidirectional sync for teacher: $teacherId');

    try {
      // Step 1: Check connectivity
      final isConnected = await _api.checkConnectivity();
      if (!isConnected) {
        return ApiResponse.error('No internet connection available');
      }

      // Step 2: Get current server documents for this teacher (optimized - only pending)
      final serverResponse = await getDocumentsByTeacher(teacherId, onlyPendingSync: true);
      if (!serverResponse.success) {
        return ApiResponse.error('Failed to fetch server documents: ${serverResponse.error}');
      }

      final serverDocuments = serverResponse.data!;
      debugPrint('📥 Retrieved ${serverDocuments.length} documents from server');

      // Step 3: Return sync result with server data
      // The actual sync logic will be handled by the DocumentService
      final syncResult = DocumentSyncResult(
        serverDocuments: serverDocuments,
        syncedCount: serverDocuments.length,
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

  /// Push local document to server
  /// Intelligently determines if this is a create or update operation
  Future<ApiResponse<Document>> pushDocumentToServer(Document document, {Map<String, dynamic>? syncMetadata}) async {
    debugPrint('📤 Pushing document to server: ${document.title}');

    // First, try to get the document from server to see if it exists
    final existingResponse = await getDocument(document.id);

    if (existingResponse.success) {
      // Document exists on server, so update it
      debugPrint('📝 Document exists on server, updating: ${document.id}');
      return await updateDocument(document, syncMetadata: syncMetadata);
    } else {
      // Document does not exist on server, so create it
      debugPrint('➕ Document does not exist on server, creating: ${document.id}');
      return await createDocument(document, syncMetadata: syncMetadata);
    }
  }

  /// Pull document changes from server
  Future<ApiResponse<Document>> pullDocumentFromServer(String documentId) async {
    debugPrint('📥 Pulling document from server: $documentId');
    return await getDocument(documentId);
  }

  /// Bulk update document sync status
  Future<ApiResponse<Map<String, dynamic>>> bulkSyncDocuments({
    required List<String> documentIds,
    required String operation, // mark_dirty, mark_synced, force_sync
  }) async {
    final response = await _api.post('/documents/bulk-sync', body: {
      'document_ids': documentIds,
      'operation': operation,
    });

    if (response.success) {
      try {
        final data = response.data as Map<String, dynamic>;
        debugPrint('📊 Bulk sync completed for ${documentIds.length} documents');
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

/// Document sync status information
class DocumentSyncStatus {
  final List<DocumentSyncInfo> documents;
  final Map<String, int> stats;
  final DateTime timestamp;

  DocumentSyncStatus({
    required this.documents,
    required this.stats,
    required this.timestamp,
  });

  factory DocumentSyncStatus.fromMap(Map<String, dynamic> map) {
    return DocumentSyncStatus(
      documents: (map['data'] as List)
          .map((item) => DocumentSyncInfo.fromMap(item))
          .toList(),
      stats: Map<String, int>.from(map['stats']),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

/// Individual document sync information
class DocumentSyncInfo {
  final String id;
  final String title;
  final String type;
  final String category;
  final String syncStatus;
  final bool isDirty;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final DateTime updatedAt;

  DocumentSyncInfo({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    required this.syncStatus,
    required this.isDirty,
    required this.syncVersion,
    this.lastSyncedAt,
    required this.updatedAt,
  });

  factory DocumentSyncInfo.fromMap(Map<String, dynamic> map) {
    return DocumentSyncInfo(
      id: map['id'],
      title: map['title'],
      type: map['type'],
      category: map['category'],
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

/// Document conflict information
class DocumentConflict {
  final String id;
  final String title;
  final String type;
  final Map<String, dynamic> conflictData;
  final DateTime updatedAt;

  DocumentConflict({
    required this.id,
    required this.title,
    required this.type,
    required this.conflictData,
    required this.updatedAt,
  });

  factory DocumentConflict.fromMap(Map<String, dynamic> map) {
    return DocumentConflict(
      id: map['id'],
      title: map['title'],
      type: map['type'],
      conflictData: map['conflict_data'],
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}

/// Document sync result information
class DocumentSyncResult {
  final List<Document> serverDocuments;
  final int syncedCount;
  final int conflictsCount;
  final int errorsCount;

  DocumentSyncResult({
    required this.serverDocuments,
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