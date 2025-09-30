import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '../models/document.dart';
import '../models/finance.dart';
import '../sync/document_sync_service.dart';
import 'finance_service.dart';
import 'database_service.dart';

/// Document Service with proper sync integration (following course service pattern)
class DocumentService {
  static final DocumentService _instance = DocumentService._internal();
  factory DocumentService() => _instance;
  DocumentService._internal();

  static DocumentService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  DocumentSyncService? _syncService;

  DocumentSyncService get syncService {
    _syncService ??= DocumentSyncService.instance;
    return _syncService!;
  }

  /// Create a new document (basic - no sync)
  Future<String> createDocument(dynamic documentData) async {
    Map<String, dynamic> data;
    if (documentData is Map<String, dynamic>) {
      data = documentData;
    } else {
      data = documentData.toMap();
    }

    debugPrint('📄 DocumentService: Creating document ${data['title']} (basic)');

    final db = await _database.database;
    await db.insert('documents', data);
    return data['id'];
  }

  /// Create a new document with sync support (FIXED - like course service)
  Future<String> createDocumentWithSync(Document document) async {
    debugPrint('🔄 DocumentService: Creating document with sync - ${document.title}');

    try {
      final documentId = await syncService.createDocumentWithSync(document);
      debugPrint('✅ DocumentService: Document created with sync tracking - $documentId');
      return documentId;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to create document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update document (FIXED - now uses sync service like course service)
  Future<void> updateDocument(dynamic document) async {
    Document documentObj;
    if (document is Map<String, dynamic>) {
      documentObj = Document.fromMap(document);
    } else {
      documentObj = document as Document;
    }

    debugPrint('🔄 DocumentService: Updating document with sync - ${documentObj.title}');

    try {
      await syncService.updateDocumentWithSync(documentObj);
      debugPrint('✅ DocumentService: Document updated with sync tracking - ${documentObj.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to update document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update document without sync (for internal operations)
  Future<void> updateDocumentLocalOnly(dynamic document) async {
    Map<String, dynamic> data;
    if (document is Map<String, dynamic>) {
      data = document;
    } else {
      data = document.toMap();
    }

    debugPrint('📄 DocumentService: Updating document locally only ${data['id']}');

    // Add sync metadata for proper sync tracking
    final now = DateTime.now();
    data.addAll({
      'updated_at': now.toIso8601String(),
      'is_dirty': 1,
      'sync_status': 'pending',
      'sync_version': (data['sync_version'] as int? ?? 1) + 1,
    });

    final db = await _database.database;
    await db.update(
      'documents',
      data,
      where: 'id = ?',
      whereArgs: [data['id']],
    );

    debugPrint('📄 DocumentService: Document marked for sync - ${data['id']}');
  }

  /// Get documents by teacher ID
  Future<List<Document>> getDocumentsByTeacher(String teacherId, {
    String? folderId,
    String? courseId,
    dynamic type,
    dynamic category,
    dynamic status,
  }) async {
    final db = await _database.database;

    List<String> whereConditions = ['teacher_id = ?'];
    List<dynamic> whereArgs = [teacherId];

    if (folderId != null) {
      whereConditions.add('folder_id = ?');
      whereArgs.add(folderId);
    }

    if (courseId != null) {
      whereConditions.add('course_id = ?');
      whereArgs.add(courseId);
    }

    final maps = await db.query(
      'documents',
      where: whereConditions.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );

    return maps.map((map) => Document.fromMap(map)).toList();
  }

  /// Get documents by course ID
  Future<List<Map<String, dynamic>>> getDocumentsByCourse(String courseId) async {
    final db = await _database.database;
    return await db.query(
      'documents',
      where: 'course_id = ? AND publication_status != ?',
      whereArgs: [courseId, 'archived'],
      orderBy: 'created_at DESC',
    );
  }

  /// Get folders by teacher ID
  Future<List<DocumentFolder>> getFoldersByTeacher(String teacherId, {String? parentFolderId}) async {
    final db = await _database.database;

    List<String> whereConditions = ['teacher_id = ?'];
    List<dynamic> whereArgs = [teacherId];

    if (parentFolderId != null) {
      whereConditions.add('parent_folder_id = ?');
      whereArgs.add(parentFolderId);
    }

    final maps = await db.query(
      'document_folders',
      where: whereConditions.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );

    // Get folders and calculate actual document counts
    List<DocumentFolder> folders = [];
    for (var map in maps) {
      // Calculate actual document count for this folder
      final documentCountResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM documents WHERE folder_id = ?',
        [map['id']],
      );
      final actualDocumentCount = documentCountResult.first['count'] as int;

      // Create folder with updated document count
      final folderMap = Map<String, dynamic>.from(map);
      folderMap['document_count'] = actualDocumentCount;

      folders.add(DocumentFolder.fromMap(folderMap));
    }

    return folders;
  }

  /// Create document file
  Future<String> createDocumentFile(String title, String content) async {
    // TODO: Implement file creation
    return 'path/to/file';
  }

  /// Create folder
  Future<void> createFolder(dynamic folder) async {
    Map<String, dynamic> data;
    if (folder is Map<String, dynamic>) {
      data = folder;
    } else {
      data = folder.toMap();
    }

    debugPrint('📁 DocumentService: Creating folder ${data['name']}');

    final db = await _database.database;
    await db.insert('document_folders', data);
  }

  /// Increment document view (FIXED - now syncs properly)
  Future<void> incrementDocumentView(String documentId) async {
    debugPrint('📄 DocumentService: Incrementing view count for document $documentId');

    final db = await _database.database;
    final now = DateTime.now();

    await db.rawUpdate(
      '''UPDATE documents
         SET view_count = view_count + 1,
             updated_at = ?,
             is_dirty = 1,
             sync_status = 'pending',
             sync_version = sync_version + 1
         WHERE id = ?''',
      [now.toIso8601String(), documentId],
    );

    debugPrint('📄 DocumentService: Document view incremented and marked for sync');
  }

  /// Duplicate document (FIXED - now syncs properly)
  Future<void> duplicateDocument(String documentId, String newTitle) async {
    debugPrint('📄 DocumentService: Duplicating document $documentId with title $newTitle');

    final db = await _database.database;

    // Get the original document
    final maps = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (maps.isNotEmpty) {
      final originalDoc = maps.first;
      final now = DateTime.now().toIso8601String();
      final newId = generateDocumentId();

      // Create new document with updated values
      final newDoc = Map<String, dynamic>.from(originalDoc);
      newDoc['id'] = newId;
      newDoc['title'] = newTitle;
      newDoc['created_at'] = now;
      newDoc['updated_at'] = now;
      newDoc['view_count'] = 0;
      newDoc['download_count'] = 0;
      newDoc['publication_status'] = 'draft';

      // Mark new document for sync
      newDoc['is_dirty'] = 1;
      newDoc['sync_status'] = 'pending';
      newDoc['sync_version'] = 1;

      await db.insert('documents', newDoc);
      debugPrint('📄 DocumentService: Document duplicated and marked for sync');
    }
  }

  /// Increment document download (FIXED - now syncs properly)
  Future<void> incrementDocumentDownload(String documentId) async {
    debugPrint('📄 DocumentService: Incrementing download count for document $documentId');

    final db = await _database.database;
    final now = DateTime.now();

    await db.rawUpdate(
      '''UPDATE documents
         SET download_count = download_count + 1,
             updated_at = ?,
             is_dirty = 1,
             sync_status = 'pending',
             sync_version = sync_version + 1
         WHERE id = ?''',
      [now.toIso8601String(), documentId],
    );

    debugPrint('📄 DocumentService: Document download incremented and marked for sync');
  }

  /// Publish document (FIXED - now uses sync service)
  Future<void> publishDocument(String documentId) async {
    debugPrint('📄 DocumentService: Publishing document $documentId');

    // Get the document first
    final db = await _database.database;
    final docs = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (docs.isEmpty) {
      debugPrint('❌ DocumentService: Document not found for publishing - $documentId');
      return;
    }

    final doc = Document.fromMap(docs.first);
    final now = DateTime.now();

    // Update document with publish status
    final updatedDoc = doc.copyWith(
      publicationStatus: PublicationStatus.published,
      publishedAt: now,
      updatedAt: now,
    );

    // Use sync service to update
    await updateDocument(updatedDoc);
    debugPrint('📄 DocumentService: Document published and synced - $documentId');
  }

  /// Unpublish document (FIXED - now uses sync service)
  Future<void> unpublishDocument(String documentId) async {
    debugPrint('📄 DocumentService: Unpublishing document $documentId');

    // Get the document first
    final db = await _database.database;
    final docs = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (docs.isEmpty) {
      debugPrint('❌ DocumentService: Document not found for unpublishing - $documentId');
      return;
    }

    final doc = Document.fromMap(docs.first);
    final now = DateTime.now();

    // Update document with draft status
    final updatedDoc = doc.copyWith(
      publicationStatus: PublicationStatus.draft,
      publishedAt: null,
      updatedAt: now,
    );

    // Use sync service to update
    await updateDocument(updatedDoc);
    debugPrint('📄 DocumentService: Document unpublished and synced - $documentId');
  }

  /// Archive document (FIXED - now uses sync service)
  Future<void> archiveDocument(String documentId) async {
    debugPrint('📄 DocumentService: Archiving document $documentId');

    // Get the document first
    final db = await _database.database;
    final docs = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (docs.isEmpty) {
      debugPrint('❌ DocumentService: Document not found for archiving - $documentId');
      return;
    }

    final doc = Document.fromMap(docs.first);
    final now = DateTime.now();

    // Update document with archived status
    final updatedDoc = doc.copyWith(
      publicationStatus: PublicationStatus.archived,
      updatedAt: now,
    );

    // Use sync service to update
    await updateDocument(updatedDoc);
    debugPrint('📄 DocumentService: Document archived and synced - $documentId');
  }

  /// Check if document can be deleted
  Future<bool> canDeleteDocument(String documentId) async {
    debugPrint('📄 DocumentService: Checking if document $documentId can be deleted');

    final db = await _database.database;
    final maps = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (maps.isEmpty) return false;

    final doc = maps.first;
    final downloadCount = doc['download_count'] as int? ?? 0;
    final paymentAmount = doc['payment_amount'] as double?;

    // Can delete if no downloads and no payment history
    return downloadCount == 0 && (paymentAmount == null || paymentAmount == 0);
  }

  /// Delete document (FIXED - now uses sync service)
  Future<void> deleteDocument(String documentId) async {
    debugPrint('🔄 DocumentService: Deleting document with sync - $documentId');

    try {
      await syncService.deleteDocumentWithSync(documentId);
      debugPrint('✅ DocumentService: Document deleted with sync tracking - $documentId');
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to delete document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Move document to folder (FIXED - now syncs properly)
  Future<void> moveDocumentToFolder(String documentId, String? folderId) async {
    debugPrint('📄 DocumentService: Moving document $documentId to folder $folderId');

    // Get the document first
    final db = await _database.database;
    final docs = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );

    if (docs.isEmpty) {
      debugPrint('❌ DocumentService: Document not found for moving - $documentId');
      return;
    }

    final doc = Document.fromMap(docs.first);
    final now = DateTime.now();

    // Update document with new folder
    final updatedDoc = doc.copyWith(
      folderId: folderId,
      updatedAt: now,
    );

    // Use sync service to update
    await updateDocument(updatedDoc);
    debugPrint('📄 DocumentService: Document moved and synced - $documentId');
  }

  /// Generate unique document ID
  String generateDocumentId() {
    return 'document_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Start sync for teacher (new method)
  void startSyncForTeacher(String teacherId) {
    debugPrint('🔄 DocumentService: Starting sync for teacher $teacherId');
    syncService.startPeriodicSync(teacherId);
  }

  /// Stop sync
  void stopSync() {
    debugPrint('🔄 DocumentService: Stopping sync');
    syncService.stopPeriodicSync();
  }

  /// Force sync all documents for teacher
  Future<void> forceSyncForTeacher(String teacherId) async {
    debugPrint('🔄 DocumentService: Force syncing all documents for teacher $teacherId');
    await syncService.forceSyncAllDocuments(teacherId);
  }

  /// Get sync status for teacher
  Future<DocumentSyncStatus> getSyncStatus(String teacherId) async {
    return await syncService.getSyncStatus(teacherId);
  }
}