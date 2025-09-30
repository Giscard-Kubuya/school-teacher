import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/document.dart';
import '../sync/document_sync_service.dart';
import '../sync/sync_models.dart';
import '../services/database_service.dart';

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

  /// Create a new document
  Future<String> createDocument(dynamic documentData) async {
    Map<String, dynamic> data;
    if (documentData is Map<String, dynamic>) {
      data = documentData;
    } else {
      data = documentData.toMap();
    }

    debugPrint('📄 DocumentService: Creating document ${data['title']}');

    final db = await _database.database;
    await db.insert('documents', data);
    return data['id'];
  }

  /// Create a new document with sync support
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
      where: 'course_id = ? AND is_active = 1',
      whereArgs: [courseId],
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

  /// Increment document view
  Future<void> incrementDocumentView(String documentId) async {
    debugPrint('📄 DocumentService: Incrementing view count for document $documentId');

    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE documents SET view_count = view_count + 1 WHERE id = ?',
      [documentId],
    );
  }

  /// Duplicate document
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

      await db.insert('documents', newDoc);
    }
  }

  /// Increment document download
  Future<void> incrementDocumentDownload(String documentId) async {
    debugPrint('📄 DocumentService: Incrementing download count for document $documentId');

    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE documents SET download_count = download_count + 1 WHERE id = ?',
      [documentId],
    );
  }

  /// Publish document
  Future<void> publishDocument(String documentId) async {
    debugPrint('📄 DocumentService: Publishing document $documentId');

    final now = DateTime.now();
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'publication_status': 'published',
        'published_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'is_dirty': 1,
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );

    debugPrint('📄 DocumentService: Document marked for sync after publish - $documentId');
  }

  /// Unpublish document
  Future<void> unpublishDocument(String documentId) async {
    debugPrint('📄 DocumentService: Unpublishing document $documentId');

    final now = DateTime.now();
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'publication_status': 'draft',
        'published_at': null,
        'updated_at': now.toIso8601String(),
        'is_dirty': 1,
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );

    debugPrint('📄 DocumentService: Document marked for sync after unpublish - $documentId');
  }

  /// Archive document
  Future<void> archiveDocument(String documentId) async {
    debugPrint('📄 DocumentService: Archiving document $documentId');

    final now = DateTime.now();
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'publication_status': 'archived',
        'updated_at': now.toIso8601String(),
        'is_dirty': 1,
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );

    debugPrint('📄 DocumentService: Document marked for sync after archive - $documentId');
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

  /// Delete document
  Future<void> deleteDocument(String documentId) async {
    debugPrint('📄 DocumentService: Deleting document $documentId');

    final db = await _database.database;
    await db.delete(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );
  }

  /// Delete document with sync support
  Future<void> deleteDocumentWithSync(String documentId) async {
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

  /// Update document (basic - no sync)
  Future<void> updateDocument(dynamic document) async {
    Map<String, dynamic> data;
    if (document is Map<String, dynamic>) {
      data = document;
    } else {
      data = document.toMap();
    }

    debugPrint('📄 DocumentService: Updating document ${data['id']} (basic)');

    final db = await _database.database;
    await db.update(
      'documents',
      data,
      where: 'id = ?',
      whereArgs: [data['id']],
    );

    debugPrint('✅ DocumentService: Document updated locally');
  }

  /// Update document with sync support (FIXED - like course service)
  Future<void> updateDocumentWithSync(Document document) async {
    debugPrint('🔄 DocumentService: Updating document with sync - ${document.title}');

    try {
      await syncService.updateDocumentWithSync(document);
      debugPrint('✅ DocumentService: Document updated with sync tracking - ${document.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to update document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Move document to folder
  Future<void> moveDocumentToFolder(String documentId, String? folderId) async {
    debugPrint('📄 DocumentService: Moving document $documentId to folder $folderId');

    final now = DateTime.now();
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'folder_id': folderId,
        'updated_at': now.toIso8601String(),
        'is_dirty': 1,
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );

    debugPrint('📄 DocumentService: Document marked for sync after move - $documentId');
  }

  /// Generate unique document ID
  String generateDocumentId() {
    return 'document_${DateTime.now().millisecondsSinceEpoch}';
  }

  // =============================================================================
  // SYNC-RELATED METHODS
  // =============================================================================

  /// Get documents with sync status information
  Future<List<Map<String, dynamic>>> getDocumentsWithSyncStatus(String teacherId) async {
    debugPrint('🔍 DocumentService: Getting documents with sync status for teacher $teacherId');

    try {
      final results = await syncService.getDocumentsWithSyncStatus(teacherId);
      debugPrint('📊 DocumentService: Found ${results.length} documents with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to get documents with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending documents for a teacher
  Future<Map<String, SyncResult>> syncAllPendingDocuments() async {
    debugPrint('🔄 DocumentService: Starting bulk sync of all pending documents');

    try {
      final results = await syncService.syncAllPendingDocuments();

      debugPrint('📊 DocumentService: Sync completed for ${results.length} documents');

      // Log detailed results
      int successful = 0, conflicts = 0, errors = 0;
      results.forEach((documentId, result) {
        if (result.success) {
          successful++;
          debugPrint('✅ DocumentService: Sync success for $documentId');
        } else if (result.conflictData != null) {
          conflicts++;
          debugPrint('⚠️ DocumentService: Conflict detected for $documentId');
        } else {
          errors++;
          debugPrint('❌ DocumentService: Sync error for $documentId - ${result.error}');
        }
      });

      debugPrint('📋 DocumentService: Sync summary - Success: $successful, Conflicts: $conflicts, Errors: $errors');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all documents for a teacher
  Future<Map<String, SyncResult>> forceSyncTeacherDocuments(String teacherId) async {
    debugPrint('🔄 DocumentService: Force syncing all documents for teacher $teacherId');

    try {
      final results = await syncService.forceSyncTeacherDocuments(teacherId);
      debugPrint('✅ DocumentService: Force sync completed for teacher $teacherId');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get sync statistics
  Future<Map<String, int>> getSyncStatistics() async {
    debugPrint('📊 DocumentService: Getting sync statistics');

    try {
      final stats = await syncService.getSyncStats();
      debugPrint('📊 DocumentService: Sync stats - Total: ${stats['total']}, Pending: ${stats['pending']}, Synced: ${stats['synced']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get documents that have conflicts
  Future<List<Map<String, dynamic>>> getConflictedDocuments() async {
    debugPrint('⚠️ DocumentService: Getting documents with conflicts');

    try {
      final conflicted = await syncService.getConflictedEntities();
      debugPrint('⚠️ DocumentService: Found ${conflicted.length} documents with conflicts');

      // Log each conflicted document
      for (final document in conflicted) {
        debugPrint('⚠️ DocumentService: Conflict in document ${document['id']} - ${document['title']}');
      }

      return conflicted;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to get conflicted documents - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific document to server
  Future<SyncResult> syncDocumentToServer(String documentId) async {
    debugPrint('🚀 DocumentService: Manually syncing document $documentId to server');

    try {
      final result = await syncService.syncDocumentToServer(documentId);

      if (result.success) {
        debugPrint('✅ DocumentService: Manual sync to server successful for $documentId');
      } else if (result.conflictData != null) {
        debugPrint('⚠️ DocumentService: Manual sync to server detected conflict for $documentId');
      } else {
        debugPrint('❌ DocumentService: Manual sync to server failed for $documentId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed manual sync to server for $documentId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific document from server
  Future<SyncResult> syncDocumentFromServer(String documentId, {String? serverId}) async {
    debugPrint('📥 DocumentService: Manually syncing document $documentId from server');

    try {
      final result = await syncService.syncDocumentFromServer(documentId, serverId: serverId);

      if (result.success) {
        debugPrint('✅ DocumentService: Manual sync from server successful for $documentId');
      } else if (result.conflictData != null) {
        debugPrint('⚠️ DocumentService: Manual sync from server detected conflict for $documentId');
      } else {
        debugPrint('❌ DocumentService: Manual sync from server failed for $documentId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed manual sync from server for $documentId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Initialize sync system (call this on app startup)
  Future<void> initializeSync() async {
    debugPrint('🚀 DocumentService: Initializing sync system');

    try {
      // Get initial sync statistics
      final stats = await getSyncStatistics();
      debugPrint('📊 DocumentService: Initial sync state - Pending: ${stats['pending']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');

      // If there are pending items, log them
      if ((stats['pending'] ?? 0) > 0) {
        debugPrint('⏳ DocumentService: Found ${stats['pending']} documents pending sync');
      }

      // If there are conflicts, log them
      if ((stats['conflicts'] ?? 0) > 0) {
        debugPrint('⚠️ DocumentService: Found ${stats['conflicts']} documents with conflicts requiring attention');
      }

      debugPrint('✅ DocumentService: Sync system initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ DocumentService: Failed to initialize sync system - $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - sync initialization failure shouldn't crash the app
    }
  }
}