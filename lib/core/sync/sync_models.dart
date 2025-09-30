import 'dart:convert';
import 'package:equatable/equatable.dart';

/// Sync status enumeration
enum SyncStatus {
  pending,    // New record, needs to be synced
  syncing,    // Currently being synced
  synced,     // Successfully synced
  conflict,   // Conflict detected, needs resolution
  error,      // Sync failed
}

/// Conflict resolution strategy
enum ConflictResolution {
  serverWins,   // Use server version
  clientWins,   // Use client version
  manualMerge,  // Require manual resolution
  skipSync,     // Skip this sync operation
}

/// Sync metadata for any entity
class SyncMetadata extends Equatable {
  final String? serverId;           // Server-side unique ID
  final SyncStatus syncStatus;      // Current sync status
  final DateTime? lastSyncedAt;     // Last successful sync timestamp
  final int syncVersion;            // Version for conflict detection
  final bool isDirty;               // Has local changes needing sync
  final String? conflictData;       // JSON string of conflicting data
  final String? syncHash;           // Hash of current data for integrity check
  final DateTime lastModified;     // When this record was last modified locally
  final int retryCount;            // Number of sync retry attempts
  final String? lastError;         // Last sync error message

  const SyncMetadata({
    this.serverId,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
    this.syncVersion = 1,
    this.isDirty = true,
    this.conflictData,
    this.syncHash,
    required this.lastModified,
    this.retryCount = 0,
    this.lastError,
  });

  factory SyncMetadata.fromMap(Map<String, dynamic> map) {
    return SyncMetadata(
      serverId: map['server_id'] as String?,
      syncStatus: SyncStatus.values.firstWhere(
        (s) => s.name == (map['sync_status'] as String),
        orElse: () => SyncStatus.pending,
      ),
      lastSyncedAt: map['last_synced_at'] != null
          ? DateTime.parse(map['last_synced_at'] as String)
          : null,
      syncVersion: (map['sync_version'] as int?) ?? 1,
      isDirty: (map['is_dirty'] as int?) == 1,
      conflictData: map['conflict_data'] as String?,
      syncHash: map['sync_hash'] as String?,
      lastModified: DateTime.parse(map['updated_at'] as String),
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastError: map['last_error'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      // Note: server_id removed - using unified ID system (local ID = server ID)
      'sync_status': syncStatus.name,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'sync_version': syncVersion,
      'is_dirty': isDirty ? 1 : 0,
      'conflict_data': conflictData,
      'sync_hash': syncHash,
      'retry_count': retryCount,
      'last_error': lastError,
    };
  }

  SyncMetadata copyWith({
    String? serverId,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? syncVersion,
    bool? isDirty,
    String? conflictData,
    String? syncHash,
    DateTime? lastModified,
    int? retryCount,
    String? lastError,
  }) {
    return SyncMetadata(
      serverId: serverId ?? this.serverId,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      isDirty: isDirty ?? this.isDirty,
      conflictData: conflictData ?? this.conflictData,
      syncHash: syncHash ?? this.syncHash,
      lastModified: lastModified ?? this.lastModified,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
    );
  }

  bool get needsSync => isDirty && syncStatus != SyncStatus.syncing;
  bool get isConflicted => syncStatus == SyncStatus.conflict;
  bool get hasErrors => syncStatus == SyncStatus.error;
  bool get isSynced => syncStatus == SyncStatus.synced && !isDirty;

  @override
  List<Object?> get props => [
        serverId,
        syncStatus,
        lastSyncedAt,
        syncVersion,
        isDirty,
        conflictData,
        syncHash,
        lastModified,
        retryCount,
        lastError,
      ];
}

/// Sync result for any operation
class SyncResult extends Equatable {
  final bool success;
  final String? error;
  final String? conflictData;
  final ConflictResolution? suggestedResolution;
  final Map<String, dynamic>? serverData;
  final DateTime timestamp;

  const SyncResult({
    required this.success,
    this.error,
    this.conflictData,
    this.suggestedResolution,
    this.serverData,
    required this.timestamp,
  });

  factory SyncResult.success({Map<String, dynamic>? serverData}) {
    return SyncResult(
      success: true,
      serverData: serverData,
      timestamp: DateTime.now(),
    );
  }

  factory SyncResult.error(String error) {
    return SyncResult(
      success: false,
      error: error,
      timestamp: DateTime.now(),
    );
  }

  factory SyncResult.conflict({
    required String conflictData,
    ConflictResolution? suggestedResolution,
    Map<String, dynamic>? serverData,
  }) {
    return SyncResult(
      success: false,
      conflictData: conflictData,
      suggestedResolution: suggestedResolution,
      serverData: serverData,
      timestamp: DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        success,
        error,
        conflictData,
        suggestedResolution,
        serverData,
        timestamp,
      ];
}

/// Sync queue item for offline operations
class SyncQueueItem extends Equatable {
  final String id;
  final String entityType;     // 'course', 'assignment', etc.
  final String entityId;       // Local ID of the entity
  final String operation;      // 'create', 'update', 'delete'
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final int priority;          // Higher number = higher priority
  final int retryCount;
  final String? lastError;

  const SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.data,
    required this.createdAt,
    this.priority = 0,
    this.retryCount = 0,
    this.lastError,
  });

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    return SyncQueueItem(
      id: map['id'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as String,
      operation: map['operation'] as String,
      data: map['data'] != null
          ? jsonDecode(map['data'] as String) as Map<String, dynamic>
          : <String, dynamic>{},
      createdAt: DateTime.parse(map['created_at'] as String),
      priority: (map['priority'] as int?) ?? 0,
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastError: map['last_error'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'data': jsonEncode(data),
      'created_at': createdAt.toIso8601String(),
      'updated_at': createdAt.toIso8601String(), // Use createdAt as initial updated_at
      'priority': priority,
      'retry_count': retryCount,
      'last_error': lastError,
    };
  }

  SyncQueueItem copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? operation,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    int? priority,
    int? retryCount,
    String? lastError,
  }) {
    return SyncQueueItem(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      priority: priority ?? this.priority,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  List<Object?> get props => [
        id,
        entityType,
        entityId,
        operation,
        data,
        createdAt,
        priority,
        retryCount,
        lastError,
      ];
}