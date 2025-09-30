import 'dart:async';
import 'package:flutter/foundation.dart';
import 'base_sync_service.dart';
import 'sync_models.dart';
import '../models/document.dart';
import '../services/database_service.dart';
import '../api/document_api_service.dart';

/// Sync service specifically for Document entities
/// Extends BaseSyncService to match the exact CourseSync Service pattern
class DocumentSyncService extends BaseSyncService<Document> {
  static final DocumentSyncService _instance = DocumentSyncService._internal();
  factory DocumentSyncService() => _instance;
  DocumentSyncService._internal();

  static DocumentSyncService get instance => _instance;

  final DatabaseService _database = DatabaseService.instance;
  final DocumentApiService _documentApi = DocumentApiService.instance;

  @override
  String get entityType => 'document';

  @override
  String get tableName => 'documents';

  @override
  String generateLocalId() {
    return 'document_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Map<String, dynamic> entityToMap(Document document) {
    return document.toMap();
  }

  @override
  Document entityFromMap(Map<String, dynamic> map) {
    return Document.fromMap(map);
  }

  @override
  SyncMetadata getSyncMetadata(Map<String, dynamic> map) {
    return SyncMetadata.fromMap(map);
  }

  @override
  Map<String, dynamic> updateMapWithSyncMetadata(
    Map<String, dynamic> map,
    SyncMetadata syncMetadata,
  ) {
    final updated = Map<String, dynamic>.from(map);
    updated.addAll(syncMetadata.toMap());
    return updated;
  }

  /// Get document by ID directly from database
  Future<Document?> getDocumentById(String documentId) async {
    final db = await _database.database;
    final maps = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [documentId],
    );
    return maps.isNotEmpty ? Document.fromMap(maps.first) : null;
  }

  /// Create document with sync support (following course pattern exactly)
  Future<String> createDocumentWithSync(Document document) async {
    debugPrint('🔄 [DOCUMENT] Creating document with sync: ${document.title}');

    try {
      final now = DateTime.now();
      final documentWithSync = document.copyWith(
        createdAt: now,
        updatedAt: now,
      );

      // Create with sync metadata
      final syncMetadata = SyncMetadata(
        syncStatus: SyncStatus.pending,
        lastModified: now,
        isDirty: true,
        syncVersion: 1,
      );

      final data = updateMapWithSyncMetadata(
        entityToMap(documentWithSync),
        syncMetadata,
      );

      // Save to local database
      final db = await database.database;
      await db.insert(tableName, data);

      // Mark as dirty with reason
      await markDirty(document.id, 'New document created');

      // Add to sync queue
      await addToSyncQueue(document.id, 'create',
          data: entityToMap(documentWithSync));

      debugPrint('✅ [DOCUMENT] Created document with sync: ${document.id}');
      return document.id;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to create document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update document with sync support (following course pattern exactly)
  Future<void> updateDocumentWithSync(Document document) async {
    debugPrint('🔄 [DOCUMENT] Updating document with sync: ${document.title}');

    try {
      final now = DateTime.now();
      final updatedDocument = document.copyWith(updatedAt: now);

      // Update locally first
      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(updatedDocument),
        where: 'id = ?',
        whereArgs: [document.id],
      );

      // Mark as dirty with reason (THIS IS THE KEY METHOD THAT WAS MISSING!)
      await markDirty(document.id, 'Document updated');

      // Add to sync queue
      await addToSyncQueue(document.id, 'update',
          data: entityToMap(updatedDocument));

      debugPrint('✅ [DOCUMENT] Updated document with sync: ${document.id}');
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to update document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete document with sync support (following course pattern exactly)
  Future<void> deleteDocumentWithSync(String documentId) async {
    debugPrint('🔄 [DOCUMENT] Deleting document with sync: $documentId');

    try {
      // Get document first
      final document = await getDocumentById(documentId);
      if (document == null) {
        debugPrint(
            '⚠️ [DOCUMENT] Document not found for deletion: $documentId');
        return;
      }

      // Soft delete - update status to archived
      final archivedDocument = document.copyWith(
        publicationStatus: PublicationStatus.archived,
        updatedAt: DateTime.now(),
      );

      final db = await database.database;
      await db.update(
        tableName,
        entityToMap(archivedDocument),
        where: 'id = ?',
        whereArgs: [documentId],
      );

      // Mark as dirty with reason
      await markDirty(documentId, 'Document deleted');

      debugPrint('✅ [DOCUMENT] Marked document for deletion: $documentId');
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to delete document with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get documents with sync status information (like course service)
  Future<List<Map<String, dynamic>>> getDocumentsWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 [DOCUMENT] Getting documents with sync status for teacher $teacherId');

    try {
      final db = await database.database;

      final results = await db.rawQuery('''
        SELECT id, title, type, category, publication_status,
               sync_status, is_dirty, sync_version, last_synced_at,
               server_id, conflict_data, last_error, retry_count,
               created_at, updated_at
        FROM documents
        WHERE teacher_id = ?
        ORDER BY updated_at DESC
      ''', [teacherId]);

      debugPrint(
          '📊 [DOCUMENT] Found ${results.length} documents with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to get documents with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending documents for a teacher (like course service)
  Future<Map<String, SyncResult>> syncAllPendingDocuments() async {
    debugPrint('🔄 [DOCUMENT] Starting bulk sync of all pending documents');

    try {
      final results = <String, SyncResult>{};

      // Get all pending documents
      final db = await database.database;
      final pendingDocs = await db.query(
        tableName,
        where: 'sync_status = ? OR is_dirty = 1',
        whereArgs: [SyncStatus.pending.name],
      );

      debugPrint(
          '📊 [DOCUMENT] Found ${pendingDocs.length} pending documents to sync');

      for (final docData in pendingDocs) {
        final documentId = docData['id'] as String;
        try {
          final result = await syncDocumentToServer(documentId);
          results[documentId] = result;
        } catch (e) {
          results[documentId] = SyncResult.error('Sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all documents for a teacher (like course service)
  Future<Map<String, SyncResult>> forceSyncTeacherDocuments(
      String teacherId) async {
    debugPrint(
        '🔄 [DOCUMENT] Force syncing all documents for teacher $teacherId');

    try {
      final results = <String, SyncResult>{};

      // Get all documents for teacher
      final db = await database.database;
      final allDocs = await db.query(
        tableName,
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
      );

      debugPrint('📊 [DOCUMENT] Force syncing ${allDocs.length} documents');

      // Mark all as dirty and sync
      for (final docData in allDocs) {
        final documentId = docData['id'] as String;
        try {
          await markDirty(documentId, 'Force sync requested');
          final result = await syncDocumentToServer(documentId);
          results[documentId] = result;
        } catch (e) {
          results[documentId] = SyncResult.error('Force sync failed: $e');
        }
      }

      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a single document to server (like course service)
  Future<SyncResult> syncDocumentToServer(String documentId) async {
    debugPrint('🔄 [DOCUMENT] Starting sync to server: $documentId');

    try {
      // Update status to syncing
      await updateSyncStatus(documentId, SyncStatus.syncing);

      // Get document data
      final document = await getDocumentById(documentId);
      if (document == null) {
        throw Exception('Document not found locally: $documentId');
      }

      // Generate hash for current data
      final documentMap = entityToMap(document);
      final currentHash = generateHash(documentMap);

      // Update hash before sync attempt
      final db = await database.database;
      await db.update(
        tableName,
        {'sync_hash': currentHash},
        where: 'id = ?',
        whereArgs: [documentId],
      );

      // Make real API call to push document to server
      final serverResponse = await _documentApi.pushDocumentToServer(document);

      if (serverResponse.success) {
        // Sync successful - LOCAL DATA WINS! Don't replace with server data
        debugPrint('✅ [DOCUMENT] Server accepted local changes: $documentId');

        // Only update sync metadata, keep local content unchanged
        await updateSyncStatus(
          documentId,
          SyncStatus.synced,
        );

        debugPrint('✅ [DOCUMENT] Successfully synced to server: $documentId');
        return SyncResult.success(serverData: documentMap);
      } else {
        // Error occurred
        await updateSyncStatus(
          documentId,
          SyncStatus.error,
          error: serverResponse.error,
        );

        debugPrint(
            '❌ [DOCUMENT] Server sync failed: $documentId - ${serverResponse.error}');
        return SyncResult.error(serverResponse.error ?? 'Unknown server error');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Sync to server failed: $documentId - $e');
      debugPrint('Stack trace: $stackTrace');

      // Update error status
      await updateSyncStatus(
        documentId,
        SyncStatus.error,
        error: e.toString(),
      );

      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Sync a single document from server (like course service)
  Future<SyncResult> syncDocumentFromServer(String documentId,
      {String? serverId}) async {
    debugPrint('📥 [DOCUMENT] Starting sync from server: $documentId');

    try {
      // TODO: Replace with actual API call
      final serverResponse =
          await _simulateServerSync({'id': documentId}, 'pull');

      if (serverResponse.success && serverResponse.serverData != null) {
        final serverData = serverResponse.serverData!;

        // Convert server data to document
        final serverDocument = entityFromMap(serverData);

        // Get local document if exists
        final localDocument = await getDocumentById(documentId);

        if (localDocument == null) {
          // New document from server - insert locally
          final syncMetadata = SyncMetadata(
            syncStatus: SyncStatus.synced,
            lastModified: DateTime.now(),
            isDirty: false,
            serverId: serverId,
          );

          final data = updateMapWithSyncMetadata(
            entityToMap(serverDocument),
            syncMetadata,
          );

          final db = await database.database;
          await db.insert(tableName, data);

          debugPrint(
              '✅ [DOCUMENT] Inserted new document from server: $documentId');
          return SyncResult.success(serverData: serverData);
        } else {
          // Update existing document
          final db = await database.database;
          await db.update(
            tableName,
            entityToMap(serverDocument),
            where: 'id = ?',
            whereArgs: [documentId],
          );

          await updateSyncStatus(
            documentId,
            SyncStatus.synced,
            serverId: serverId,
          );

          debugPrint('✅ [DOCUMENT] Updated document from server: $documentId');
          return SyncResult.success(serverData: serverData);
        }
      } else {
        debugPrint(
            '❌ [DOCUMENT] Server sync failed: $documentId - ${serverResponse.error}');
        return SyncResult.error(
            serverResponse.error ?? 'Failed to fetch from server');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Sync from server failed: $documentId - $e');
      debugPrint('Stack trace: $stackTrace');
      return SyncResult.error('Sync failed: $e');
    }
  }

  /// Get sync statistics (like course service)
  @override
  Future<Map<String, int>> getSyncStats() async {
    debugPrint('📊 [DOCUMENT] Getting sync statistics');

    try {
      final db = await database.database;

      final totalResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      final pendingResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ? OR is_dirty = 1',
          [SyncStatus.pending.name]);
      final syncedResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ? AND is_dirty = 0',
          [SyncStatus.synced.name]);
      final conflictResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
          [SyncStatus.conflict.name]);
      final errorResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE sync_status = ?',
          [SyncStatus.error.name]);

      final stats = {
        'total': totalResult.first['count'] as int,
        'pending': pendingResult.first['count'] as int,
        'synced': syncedResult.first['count'] as int,
        'conflicts': conflictResult.first['count'] as int,
        'errors': errorResult.first['count'] as int,
      };

      debugPrint('📊 [DOCUMENT] Sync stats: $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get documents that have conflicts (like course service)
  @override
  Future<List<Map<String, dynamic>>> getConflictedEntities() async {
    debugPrint('⚠️ [DOCUMENT] Getting documents with conflicts');

    try {
      final db = await database.database;

      final results = await db.query(
        tableName,
        where: 'sync_status = ?',
        whereArgs: [SyncStatus.conflict.name],
        orderBy: 'updated_at DESC',
      );

      debugPrint(
          '⚠️ [DOCUMENT] Found ${results.length} documents with conflicts');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ [DOCUMENT] Failed to get conflicted documents - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Simulate server sync (replace with actual API calls)
  Future<SyncResult> _simulateServerSync(
      Map<String, dynamic> data, String operation) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // For now, just return success
    // TODO: Replace with actual API integration
    return SyncResult.success(
        serverData: {'server_id': 'server_${data['id']}'});
  }
}
