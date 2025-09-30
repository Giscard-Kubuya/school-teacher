import 'package:equatable/equatable.dart';

class Teacher extends Equatable {
  final String id;
  final String username;
  final String? email;
  final String fullName;
  final String? bio;
  final String university;
  final String? department;
  final String? passwordHash; // Password hash for sync purposes
  final String? profileImagePath;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Sync metadata fields (unified ID system - no serverId needed)
  final String syncStatus;
  final DateTime? lastSyncedAt;
  final int syncVersion;
  final bool isDirty;
  final String? conflictData;
  final String? syncHash;

  const Teacher({
    required this.id,
    required this.username,
    this.email,
    required this.fullName,
    this.bio,
    required this.university,
    this.department,
    this.passwordHash,
    this.profileImagePath,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,

    // Sync metadata fields with defaults
    this.syncStatus = 'pending',
    this.lastSyncedAt,
    this.syncVersion = 1,
    this.isDirty = true,
    this.conflictData,
    this.syncHash,
  });

  factory Teacher.fromMap(Map<String, dynamic> map) {
    return Teacher(
      id: map['id'] as String,
      username: map['username'] as String,
      email: map['email'] as String?,
      fullName: map['full_name'] as String,
      bio: map['bio'] as String?,
      university: map['university'] as String,
      department: map['department'] as String?,
      passwordHash: map['password_hash'] as String?,
      profileImagePath: map['profile_image_path'] as String?,
      isActive: map['is_active'] is bool
          ? (map['is_active'] as bool)
          : (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),

      // Sync metadata fields
      syncStatus: (map['sync_status'] as String?) ?? 'pending',
      lastSyncedAt: map['last_synced_at'] != null
          ? DateTime.parse(map['last_synced_at'] as String)
          : null,
      syncVersion: (map['sync_version'] as int?) ?? 1,
      isDirty: map['is_dirty'] is bool
          ? (map['is_dirty'] as bool)
          : (map['is_dirty'] as int?) == 1,
      conflictData: map['conflict_data'] as String?,
      syncHash: map['sync_hash'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'full_name': fullName,
      'bio': bio,
      'university': university,
      'department': department,
      'password_hash': passwordHash, // Include password hash for sync
      'profile_image_path': profileImagePath,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),

      // Sync metadata fields
      'sync_status': syncStatus,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'sync_version': syncVersion,
      'is_dirty': isDirty ? 1 : 0,
      'conflict_data': conflictData,
      'sync_hash': syncHash,
    };
  }

  /// Convert teacher to map for API requests (preserves original data types)
  Map<String, dynamic> toApiMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'full_name': fullName,
      'bio': bio,
      'university': university,
      'department': department,
      'password_hash': passwordHash, // Include password hash for API sync
      'profile_image_path': profileImagePath,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),

      // Include sync metadata for API
      'sync_status': syncStatus,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'sync_version': syncVersion,
      'is_dirty': isDirty,
      'conflict_data': conflictData,
      'sync_hash': syncHash,
    };
  }

  Teacher copyWith({
    String? id,
    String? username,
    String? email,
    String? fullName,
    String? bio,
    String? university,
    String? department,
    String? passwordHash,
    String? profileImagePath,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,

    // Sync metadata fields
    String? syncStatus,
    DateTime? lastSyncedAt,
    int? syncVersion,
    bool? isDirty,
    String? conflictData,
    String? syncHash,
  }) {
    return Teacher(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      bio: bio ?? this.bio,
      university: university ?? this.university,
      department: department ?? this.department,
      passwordHash: passwordHash ?? this.passwordHash,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,

      // Sync metadata fields
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      isDirty: isDirty ?? this.isDirty,
      conflictData: conflictData ?? this.conflictData,
      syncHash: syncHash ?? this.syncHash,
    );
  }

  @override
  List<Object?> get props => [
        id,
        username,
        email,
        fullName,
        bio,
        university,
        department,
        passwordHash,
        profileImagePath,
        isActive,
        createdAt,
        updatedAt,
        // Include sync metadata in equality comparison
        syncStatus,
        lastSyncedAt,
        syncVersion,
        isDirty,
        conflictData,
        syncHash,
      ];

  @override
  String toString() {
    return 'Teacher(id: $id, username: $username, fullName: $fullName, university: $university)';
  }
}