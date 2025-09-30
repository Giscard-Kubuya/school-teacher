import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/document.dart';
import '../sync/document_sync_service.dart';
import '../services/database_service.dart';
import '../sync/sync_models.dart';

/// Enhanced Document Service with full sync integration
/// This mirrors the EnhancedCourseService pattern exactly to ensure documents sync like courses do
class EnhancedDocumentService {
  static final EnhancedDocumentService _instance = EnhancedDocumentService._internal();
  factory EnhancedDocumentService() => _instance;
  EnhancedDocumentService._internal();

  static EnhancedDocumentService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final DocumentSyncService _syncService = DocumentSyncService.instance;

  // Event stream for UI updates
  final StreamController<DocumentServiceEvent> _eventController = StreamController<DocumentServiceEvent>.broadcast();
  Stream<DocumentServiceEvent> get eventStream => _eventController.stream;

  // Cache for frequently accessed data
  final Map<String, List<Document>> _documentsCache = {};
  Timer? _cacheCleanupTimer;

  /// Initialize the service
  void initialize() {
    debugPrint('📄 EnhancedDocumentService: Initializing...');

    // Setup cache cleanup timer
    _cacheCleanupTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      _cleanupCache();
    });
  }

  /// Create a new document (following enhanced course service pattern)
  Future<String> createDocument(Document document) async {
    debugPrint('📄 EnhancedDocumentService: Creating document ${document.title}');

    _emitEvent(DocumentServiceEvent(
      type: DocumentServiceEventType.creating,
      message: 'Creating document ${document.title}...',
    ));

    try {
      // Step 1: Create locally first with sync tracking
      final documentId = await _createDocumentLocally(document);

      // Step 2: Trigger immediate sync if connected
      _triggerImmediateSync(document.teacherId);

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.created,
        message: 'Document ${document.title} created successfully',
        data: {'documentId': documentId},
      ));

      // Step 3: Refresh documents cache
      await _refreshDocumentsForTeacher(document.teacherId);

      debugPrint('✅ EnhancedDocumentService: Document created and sync initiated - $documentId');
      return documentId;

    } catch (e, stackTrace) {
      debugPrint('❌ EnhancedDocumentService: Failed to create document - $e');
      debugPrint('Stack trace: $stackTrace');

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.error,
        message: 'Failed to create document: $e',
        error: e.toString(),
      ));

      rethrow;
    }
  }

  /// Update document (FIXED - follows enhanced course service pattern)
  Future<void> updateDocument(Document document) async {
    debugPrint('✏️ EnhancedDocumentService: Updating document ${document.title}');

    _emitEvent(DocumentServiceEvent(
      type: DocumentServiceEventType.updating,
      message: 'Updating document ${document.title}...',
    ));

    try {
      // Step 1: Update locally first
      await _updateDocumentLocally(document);

      // Step 2: Trigger immediate sync if connected
      _triggerImmediateSync(document.teacherId);

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.updated,
        message: 'Document ${document.title} updated successfully',
      ));

      // Step 3: Refresh documents cache
      await _refreshDocumentsForTeacher(document.teacherId);

      debugPrint('✅ EnhancedDocumentService: Document updated and sync initiated - ${document.id}');

    } catch (e, stackTrace) {
      debugPrint('❌ EnhancedDocumentService: Failed to update document - $e');
      debugPrint('Stack trace: $stackTrace');

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.error,
        message: 'Failed to update document: $e',
        error: e.toString(),
      ));

      rethrow;
    }
  }

  /// Delete document (following enhanced course service pattern)
  Future<void> deleteDocument(String documentId) async {
    debugPrint('🗑️ EnhancedDocumentService: Deleting document $documentId');

    _emitEvent(DocumentServiceEvent(
      type: DocumentServiceEventType.deleting,
      message: 'Deleting document...',
    ));

    try {
      // Get document info before deletion
      final document = await getDocumentById(documentId);
      if (document == null) {
        throw Exception('Document not found');
      }

      // Step 1: Delete with sync tracking
      await _syncService.deleteDocumentWithSync(documentId);

      // Step 2: Trigger immediate sync
      _triggerImmediateSync(document.teacherId);

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.deleted,
        message: 'Document deleted successfully',
      ));

      // Step 3: Refresh documents cache
      await _refreshDocumentsForTeacher(document.teacherId);

      debugPrint('✅ EnhancedDocumentService: Document deleted and sync initiated - $documentId');

    } catch (e, stackTrace) {
      debugPrint('❌ EnhancedDocumentService: Failed to delete document - $e');
      debugPrint('Stack trace: $stackTrace');

      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.error,
        message: 'Failed to delete document: $e',
        error: e.toString(),
      ));

      rethrow;
    }
  }

  /// Get documents by teacher with caching
  Future<List<Document>> getDocumentsByTeacher(String teacherId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _documentsCache.containsKey(teacherId)) {
      debugPrint('📄 EnhancedDocumentService: Returning cached documents for teacher $teacherId');
      return _documentsCache[teacherId]!;
    }

    debugPrint('📄 EnhancedDocumentService: Fetching documents for teacher $teacherId');

    try {
      final db = await _database.database;
      final maps = await db.query(
        'documents',
        where: 'teacher_id = ? AND publication_status != ?',
        whereArgs: [teacherId, 'archived'],
        orderBy: 'updated_at DESC',
      );

      final documents = maps.map((map) => Document.fromMap(map)).toList();

      // Cache the results
      _documentsCache[teacherId] = documents;

      debugPrint('📄 EnhancedDocumentService: Found ${documents.length} documents for teacher $teacherId');
      return documents;

    } catch (e) {
      debugPrint('❌ EnhancedDocumentService: Error fetching documents for teacher $teacherId: $e');
      rethrow;
    }
  }

  /// Get document by ID
  Future<Document?> getDocumentById(String documentId) async {
    try {
      final db = await _database.database;
      final maps = await db.query(
        'documents',
        where: 'id = ?',
        whereArgs: [documentId],
      );

      if (maps.isEmpty) return null;
      return Document.fromMap(maps.first);

    } catch (e) {
      debugPrint('❌ EnhancedDocumentService: Error fetching document $documentId: $e');
      return null;
    }
  }

  /// Create document locally with sync metadata (following course pattern)
  Future<String> _createDocumentLocally(Document document) async {
    final db = await _database.database;
    final now = DateTime.now();

    final documentData = document.copyWith(
      createdAt: now,
      updatedAt: now,
    ).toMap();

    // Add sync metadata - mark as dirty and pending sync
    documentData.addAll({
      'is_dirty': 1,
      'sync_status': SyncStatus.pending.name,
      'sync_version': 1,
      'last_synced_at': now.toIso8601String(),
    });

    await db.insert('documents', documentData);
    debugPrint('✅ EnhancedDocumentService: Document saved locally with sync metadata');

    return document.id;
  }

  /// Update document locally with sync metadata (following course pattern)
  Future<void> _updateDocumentLocally(Document document) async {
    final db = await _database.database;
    final now = DateTime.now();

    final updatedDocument = document.copyWith(updatedAt: now);
    final documentData = updatedDocument.toMap();

    // Get current sync version
    final existingDocs = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [document.id],
    );

    final currentSyncVersion = existingDocs.isNotEmpty
        ? (existingDocs.first['sync_version'] as int? ?? 1)
        : 1;

    // Add sync metadata - mark as dirty and increment version
    documentData.addAll({
      'is_dirty': 1,
      'sync_status': SyncStatus.pending.name,
      'sync_version': currentSyncVersion + 1,
      'last_synced_at': now.toIso8601String(),
    });

    await db.update(
      'documents',
      documentData,
      where: 'id = ?',
      whereArgs: [document.id],
    );

    debugPrint('✅ EnhancedDocumentService: Document updated locally and marked for sync - ${document.id}');
  }

  /// Trigger immediate sync (non-blocking, following course pattern)
  void _triggerImmediateSync(String teacherId) {
    debugPrint('🔄 EnhancedDocumentService: Triggering immediate sync for teacher $teacherId');

    // Run sync in background without blocking the UI
    Future.delayed(Duration.zero, () async {
      try {
        await _syncService.syncDocumentsForTeacher(teacherId);
      } catch (e) {
        debugPrint('❌ EnhancedDocumentService: Background sync failed: $e');

        _emitEvent(DocumentServiceEvent(
          type: DocumentServiceEventType.syncFailed,
          message: 'Background sync failed: $e',
          error: e.toString(),
        ));
      }
    });
  }

  /// Refresh documents cache for teacher
  Future<void> _refreshDocumentsForTeacher(String teacherId) async {
    try {
      // Force refresh cache
      _documentsCache.remove(teacherId);
      await getDocumentsByTeacher(teacherId);
    } catch (e) {
      debugPrint('❌ EnhancedDocumentService: Error refreshing documents cache: $e');
    }
  }

  /// Start sync for teacher
  void startSyncForTeacher(String teacherId) {
    debugPrint('🔄 EnhancedDocumentService: Starting sync for teacher $teacherId');
    _syncService.startPeriodicSync(teacherId);
  }

  /// Stop sync
  void stopSync() {
    debugPrint('🔄 EnhancedDocumentService: Stopping sync');
    _syncService.stopPeriodicSync();
  }

  /// Get sync status
  Future<DocumentSyncStatus> getSyncStatus(String teacherId) async {
    return await _syncService.getSyncStatus(teacherId);
  }

  /// Force sync all documents
  Future<void> forceSyncForTeacher(String teacherId) async {
    _emitEvent(DocumentServiceEvent(
      type: DocumentServiceEventType.syncing,
      message: 'Force syncing all documents...',
    ));

    try {
      final result = await _syncService.forceSyncAllDocuments(teacherId);

      if (result.success) {
        _emitEvent(DocumentServiceEvent(
          type: DocumentServiceEventType.synced,
          message: 'All documents synced successfully',
        ));
      } else {
        _emitEvent(DocumentServiceEvent(
          type: DocumentServiceEventType.syncFailed,
          message: 'Force sync failed: ${result.error}',
          error: result.error,
        ));
      }

      // Refresh cache
      await _refreshDocumentsForTeacher(teacherId);

    } catch (e) {
      _emitEvent(DocumentServiceEvent(
        type: DocumentServiceEventType.syncFailed,
        message: 'Force sync failed: $e',
        error: e.toString(),
      ));
      rethrow;
    }
  }

  /// Emit event to listeners
  void _emitEvent(DocumentServiceEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Clean up old cache entries
  void _cleanupCache() {
    if (_documentsCache.length > 10) { // Keep cache reasonable
      debugPrint('📄 EnhancedDocumentService: Cleaning up cache...');
      _documentsCache.clear();
    }
  }

  /// Dispose resources
  void dispose() {
    debugPrint('📄 EnhancedDocumentService: Disposing resources');
    _cacheCleanupTimer?.cancel();
    _eventController.close();
    _documentsCache.clear();
    _syncService.dispose();
  }
}

/// Document service events for UI updates
class DocumentServiceEvent {
  final DocumentServiceEventType type;
  final String message;
  final String? error;
  final Map<String, dynamic>? data;
  final DateTime timestamp;

  DocumentServiceEvent({
    required this.type,
    required this.message,
    this.error,
    this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() {
    return 'DocumentServiceEvent(type: $type, message: $message, error: $error)';
  }
}

/// Document service event types
enum DocumentServiceEventType {
  creating,
  created,
  updating,
  updated,
  deleting,
  deleted,
  syncing,
  synced,
  syncFailed,
  error,
}