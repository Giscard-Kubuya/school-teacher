import 'package:flutter/material.dart';

enum MessageType {
  text,
  image,
  file,
  audio,
  video,
  link,
  announcement,
  poll,
  assignment_reminder,
  grade_notification,
  system,
}

extension MessageTypeExtension on MessageType {
  String get displayName {
    switch (this) {
      case MessageType.text:
        return 'Text';
      case MessageType.image:
        return 'Image';
      case MessageType.file:
        return 'File';
      case MessageType.audio:
        return 'Audio';
      case MessageType.video:
        return 'Video';
      case MessageType.link:
        return 'Link';
      case MessageType.announcement:
        return 'Announcement';
      case MessageType.poll:
        return 'Poll';
      case MessageType.assignment_reminder:
        return 'Assignment Reminder';
      case MessageType.grade_notification:
        return 'Grade Notification';
      case MessageType.system:
        return 'System';
    }
  }

  IconData get icon {
    switch (this) {
      case MessageType.text:
        return Icons.message;
      case MessageType.image:
        return Icons.image;
      case MessageType.file:
        return Icons.attach_file;
      case MessageType.audio:
        return Icons.audiotrack;
      case MessageType.video:
        return Icons.videocam;
      case MessageType.link:
        return Icons.link;
      case MessageType.announcement:
        return Icons.campaign;
      case MessageType.poll:
        return Icons.poll;
      case MessageType.assignment_reminder:
        return Icons.assignment_late;
      case MessageType.grade_notification:
        return Icons.grade;
      case MessageType.system:
        return Icons.info;
    }
  }
}

enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed,
}

extension MessageStatusExtension on MessageStatus {
  String get displayName {
    switch (this) {
      case MessageStatus.sending:
        return 'Sending';
      case MessageStatus.sent:
        return 'Sent';
      case MessageStatus.delivered:
        return 'Delivered';
      case MessageStatus.read:
        return 'Read';
      case MessageStatus.failed:
        return 'Failed';
    }
  }

  IconData get icon {
    switch (this) {
      case MessageStatus.sending:
        return Icons.schedule;
      case MessageStatus.sent:
        return Icons.check;
      case MessageStatus.delivered:
        return Icons.done_all;
      case MessageStatus.read:
        return Icons.done_all;
      case MessageStatus.failed:
        return Icons.error;
    }
  }

  Color get color {
    switch (this) {
      case MessageStatus.sending:
        return Colors.grey;
      case MessageStatus.sent:
        return Colors.grey;
      case MessageStatus.delivered:
        return Colors.blue;
      case MessageStatus.read:
        return Colors.blue;
      case MessageStatus.failed:
        return Colors.red;
    }
  }
}

enum ChatType {
  direct,
  course_channel,
  study_group,
  announcement_channel,
  help_desk,
}

extension ChatTypeExtension on ChatType {
  String get displayName {
    switch (this) {
      case ChatType.direct:
        return 'Direct Message';
      case ChatType.course_channel:
        return 'Course Channel';
      case ChatType.study_group:
        return 'Study Group';
      case ChatType.announcement_channel:
        return 'Announcements';
      case ChatType.help_desk:
        return 'Help Desk';
    }
  }

  IconData get icon {
    switch (this) {
      case ChatType.direct:
        return Icons.person;
      case ChatType.course_channel:
        return Icons.school;
      case ChatType.study_group:
        return Icons.group;
      case ChatType.announcement_channel:
        return Icons.campaign;
      case ChatType.help_desk:
        return Icons.help;
    }
  }
}

enum MessagePriority {
  low,
  normal,
  high,
  urgent,
}

extension MessagePriorityExtension on MessagePriority {
  String get displayName {
    switch (this) {
      case MessagePriority.low:
        return 'Low';
      case MessagePriority.normal:
        return 'Normal';
      case MessagePriority.high:
        return 'High';
      case MessagePriority.urgent:
        return 'Urgent';
    }
  }

  Color get color {
    switch (this) {
      case MessagePriority.low:
        return Colors.green;
      case MessagePriority.normal:
        return Colors.blue;
      case MessagePriority.high:
        return Colors.orange;
      case MessagePriority.urgent:
        return Colors.red;
    }
  }
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String senderRole; // 'teacher', 'student'
  final String content;
  final MessageType type;
  final MessageStatus status;
  final MessagePriority priority;

  // Metadata
  final String? replyToMessageId;
  final List<String> attachments;
  final Map<String, dynamic>? metadata;
  final List<String> mentions; // User IDs mentioned in message
  final List<String> reactions; // Emoji reactions

  // Timestamps
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? readAt;
  final DateTime? deletedAt;

  // Message-specific data
  final String? linkUrl;
  final String? linkTitle;
  final String? linkDescription;
  final String? thumbnailUrl;

  // Poll data (if type is poll)
  final List<PollOption>? pollOptions;
  final bool? allowMultipleVotes;
  final DateTime? pollExpiresAt;

  // System message data
  final String? systemEventType;
  final Map<String, dynamic>? systemEventData;

  // Threading
  final int threadCount;
  final DateTime? lastThreadActivity;

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.content,
    required this.type,
    required this.status,
    this.priority = MessagePriority.normal,
    this.replyToMessageId,
    this.attachments = const [],
    this.metadata,
    this.mentions = const [],
    this.reactions = const [],
    required this.createdAt,
    this.updatedAt,
    this.readAt,
    this.deletedAt,
    this.linkUrl,
    this.linkTitle,
    this.linkDescription,
    this.thumbnailUrl,
    this.pollOptions,
    this.allowMultipleVotes,
    this.pollExpiresAt,
    this.systemEventType,
    this.systemEventData,
    this.threadCount = 0,
    this.lastThreadActivity,
  });

  // Computed properties
  bool get isRead => readAt != null;
  bool get isDeleted => deletedAt != null;
  bool get isEdited => updatedAt != null && updatedAt!.isAfter(createdAt);
  bool get hasAttachments => attachments.isNotEmpty;
  bool get hasMentions => mentions.isNotEmpty;
  bool get hasReactions => reactions.isNotEmpty;
  bool get isReply => replyToMessageId != null;
  bool get isPoll => type == MessageType.poll && pollOptions != null;
  bool get isSystem => type == MessageType.system;
  bool get hasThread => threadCount > 0;

  // Factory constructors
  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: map['id'] ?? '',
      chatId: map['chatId'] ?? '',
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      senderRole: map['senderRole'] ?? '',
      content: map['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => MessageType.text,
      ),
      status: MessageStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MessageStatus.sent,
      ),
      priority: MessagePriority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => MessagePriority.normal,
      ),
      replyToMessageId: map['replyToMessageId'],
      attachments: List<String>.from(map['attachments'] ?? []),
      metadata: map['metadata'],
      mentions: List<String>.from(map['mentions'] ?? []),
      reactions: List<String>.from(map['reactions'] ?? []),
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : null,
      readAt: map['readAt'] != null ? DateTime.parse(map['readAt']) : null,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt']) : null,
      linkUrl: map['linkUrl'],
      linkTitle: map['linkTitle'],
      linkDescription: map['linkDescription'],
      thumbnailUrl: map['thumbnailUrl'],
      pollOptions: map['pollOptions'] != null
          ? (map['pollOptions'] as List).map((p) => PollOption.fromMap(p)).toList()
          : null,
      allowMultipleVotes: map['allowMultipleVotes'],
      pollExpiresAt: map['pollExpiresAt'] != null ? DateTime.parse(map['pollExpiresAt']) : null,
      systemEventType: map['systemEventType'],
      systemEventData: map['systemEventData'],
      threadCount: map['threadCount'] ?? 0,
      lastThreadActivity: map['lastThreadActivity'] != null
          ? DateTime.parse(map['lastThreadActivity']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatId': chatId,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'content': content,
      'type': type.name,
      'status': status.name,
      'priority': priority.name,
      'replyToMessageId': replyToMessageId,
      'attachments': attachments,
      'metadata': metadata,
      'mentions': mentions,
      'reactions': reactions,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'readAt': readAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'linkUrl': linkUrl,
      'linkTitle': linkTitle,
      'linkDescription': linkDescription,
      'thumbnailUrl': thumbnailUrl,
      'pollOptions': pollOptions?.map((p) => p.toMap()).toList(),
      'allowMultipleVotes': allowMultipleVotes,
      'pollExpiresAt': pollExpiresAt?.toIso8601String(),
      'systemEventType': systemEventType,
      'systemEventData': systemEventData,
      'threadCount': threadCount,
      'lastThreadActivity': lastThreadActivity?.toIso8601String(),
    };
  }

  Message copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? content,
    MessageType? type,
    MessageStatus? status,
    MessagePriority? priority,
    String? replyToMessageId,
    List<String>? attachments,
    Map<String, dynamic>? metadata,
    List<String>? mentions,
    List<String>? reactions,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? readAt,
    DateTime? deletedAt,
    String? linkUrl,
    String? linkTitle,
    String? linkDescription,
    String? thumbnailUrl,
    List<PollOption>? pollOptions,
    bool? allowMultipleVotes,
    DateTime? pollExpiresAt,
    String? systemEventType,
    Map<String, dynamic>? systemEventData,
    int? threadCount,
    DateTime? lastThreadActivity,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      attachments: attachments ?? this.attachments,
      metadata: metadata ?? this.metadata,
      mentions: mentions ?? this.mentions,
      reactions: reactions ?? this.reactions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      readAt: readAt ?? this.readAt,
      deletedAt: deletedAt ?? this.deletedAt,
      linkUrl: linkUrl ?? this.linkUrl,
      linkTitle: linkTitle ?? this.linkTitle,
      linkDescription: linkDescription ?? this.linkDescription,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      pollOptions: pollOptions ?? this.pollOptions,
      allowMultipleVotes: allowMultipleVotes ?? this.allowMultipleVotes,
      pollExpiresAt: pollExpiresAt ?? this.pollExpiresAt,
      systemEventType: systemEventType ?? this.systemEventType,
      systemEventData: systemEventData ?? this.systemEventData,
      threadCount: threadCount ?? this.threadCount,
      lastThreadActivity: lastThreadActivity ?? this.lastThreadActivity,
    );
  }
}

class Chat {
  final String id;
  final String name;
  final String? description;
  final ChatType type;
  final String? courseId;
  final String? courseName;
  final List<String> participants; // User IDs
  final List<ChatParticipant> participantDetails;
  final String? avatarUrl;
  final bool isArchived;
  final bool isMuted;
  final bool isPinned;

  // Settings
  final bool allowStudentMessages;
  final bool allowFileSharing;
  final bool allowPolls;
  final bool isReadOnly;
  final bool requireModeration;

  // Metadata
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Message? lastMessage;
  final int unreadCount;
  final DateTime? lastReadAt;

  // Permissions
  final List<String> moderators;
  final List<String> admins;

  const Chat({
    required this.id,
    required this.name,
    this.description,
    required this.type,
    this.courseId,
    this.courseName,
    required this.participants,
    this.participantDetails = const [],
    this.avatarUrl,
    this.isArchived = false,
    this.isMuted = false,
    this.isPinned = false,
    this.allowStudentMessages = true,
    this.allowFileSharing = true,
    this.allowPolls = false,
    this.isReadOnly = false,
    this.requireModeration = false,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessage,
    this.unreadCount = 0,
    this.lastReadAt,
    this.moderators = const [],
    this.admins = const [],
  });

  // Computed properties
  bool get hasUnreadMessages => unreadCount > 0;
  bool get isGroup => participants.length > 2;
  bool get isDirect => type == ChatType.direct && participants.length == 2;
  bool get isCourseChannel => type == ChatType.course_channel;

  String getDisplayName(String currentUserId) {
    if (type == ChatType.direct && participants.length == 2) {
      final otherParticipant = participantDetails.firstWhere(
        (p) => p.userId != currentUserId,
        orElse: () => ChatParticipant(
          userId: '',
          name: 'Unknown',
          role: '',
          joinedAt: DateTime.now(),
        ),
      );
      return otherParticipant.name;
    }
    return name;
  }

  // Factory constructors
  factory Chat.fromMap(Map<String, dynamic> map) {
    return Chat(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'],
      type: ChatType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ChatType.direct,
      ),
      courseId: map['courseId'],
      courseName: map['courseName'],
      participants: List<String>.from(map['participants'] ?? []),
      participantDetails: map['participantDetails'] != null
          ? (map['participantDetails'] as List)
              .map((p) => ChatParticipant.fromMap(p))
              .toList()
          : [],
      avatarUrl: map['avatarUrl'],
      isArchived: map['isArchived'] ?? false,
      isMuted: map['isMuted'] ?? false,
      isPinned: map['isPinned'] ?? false,
      allowStudentMessages: map['allowStudentMessages'] ?? true,
      allowFileSharing: map['allowFileSharing'] ?? true,
      allowPolls: map['allowPolls'] ?? false,
      isReadOnly: map['isReadOnly'] ?? false,
      requireModeration: map['requireModeration'] ?? false,
      createdBy: map['createdBy'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
      lastMessage: map['lastMessage'] != null ? Message.fromMap(map['lastMessage']) : null,
      unreadCount: map['unreadCount'] ?? 0,
      lastReadAt: map['lastReadAt'] != null ? DateTime.parse(map['lastReadAt']) : null,
      moderators: List<String>.from(map['moderators'] ?? []),
      admins: List<String>.from(map['admins'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'courseId': courseId,
      'courseName': courseName,
      'participants': participants,
      'participantDetails': participantDetails.map((p) => p.toMap()).toList(),
      'avatarUrl': avatarUrl,
      'isArchived': isArchived,
      'isMuted': isMuted,
      'isPinned': isPinned,
      'allowStudentMessages': allowStudentMessages,
      'allowFileSharing': allowFileSharing,
      'allowPolls': allowPolls,
      'isReadOnly': isReadOnly,
      'requireModeration': requireModeration,
      'createdBy': createdBy,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'lastMessage': lastMessage?.toMap(),
      'unreadCount': unreadCount,
      'lastReadAt': lastReadAt?.toIso8601String(),
      'moderators': moderators,
      'admins': admins,
    };
  }
}

class ChatParticipant {
  final String userId;
  final String name;
  final String role; // 'teacher', 'student', 'ta'
  final String? avatarUrl;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime joinedAt;
  final bool isMuted;
  final bool canSendMessages;
  final bool canManageChat;

  const ChatParticipant({
    required this.userId,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.isOnline = false,
    this.lastSeen,
    required this.joinedAt,
    this.isMuted = false,
    this.canSendMessages = true,
    this.canManageChat = false,
  });

  factory ChatParticipant.fromMap(Map<String, dynamic> map) {
    return ChatParticipant(
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] ?? '',
      avatarUrl: map['avatarUrl'],
      isOnline: map['isOnline'] ?? false,
      lastSeen: map['lastSeen'] != null ? DateTime.parse(map['lastSeen']) : null,
      joinedAt: DateTime.parse(map['joinedAt']),
      isMuted: map['isMuted'] ?? false,
      canSendMessages: map['canSendMessages'] ?? true,
      canManageChat: map['canManageChat'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'role': role,
      'avatarUrl': avatarUrl,
      'isOnline': isOnline,
      'lastSeen': lastSeen?.toIso8601String(),
      'joinedAt': joinedAt.toIso8601String(),
      'isMuted': isMuted,
      'canSendMessages': canSendMessages,
      'canManageChat': canManageChat,
    };
  }
}

class PollOption {
  final String id;
  final String text;
  final int votes;
  final List<String> voters; // User IDs who voted for this option

  const PollOption({
    required this.id,
    required this.text,
    this.votes = 0,
    this.voters = const [],
  });

  factory PollOption.fromMap(Map<String, dynamic> map) {
    return PollOption(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      votes: map['votes'] ?? 0,
      voters: List<String>.from(map['voters'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'votes': votes,
      'voters': voters,
    };
  }
}

class MessageAttachment {
  final String id;
  final String messageId;
  final String fileName;
  final String fileUrl;
  final String mimeType;
  final int fileSize;
  final String? thumbnailUrl;
  final Map<String, dynamic>? metadata;
  final DateTime uploadedAt;

  const MessageAttachment({
    required this.id,
    required this.messageId,
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSize,
    this.thumbnailUrl,
    this.metadata,
    required this.uploadedAt,
  });

  bool get isImage => mimeType.startsWith('image/');
  bool get isVideo => mimeType.startsWith('video/');
  bool get isAudio => mimeType.startsWith('audio/');
  bool get isDocument => !isImage && !isVideo && !isAudio;

  String get formattedFileSize {
    if (fileSize < 1024) return '${fileSize}B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)}KB';
    if (fileSize < 1024 * 1024 * 1024) return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  factory MessageAttachment.fromMap(Map<String, dynamic> map) {
    return MessageAttachment(
      id: map['id'] ?? '',
      messageId: map['messageId'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      mimeType: map['mimeType'] ?? '',
      fileSize: map['fileSize'] ?? 0,
      thumbnailUrl: map['thumbnailUrl'],
      metadata: map['metadata'],
      uploadedAt: DateTime.parse(map['uploadedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'messageId': messageId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'mimeType': mimeType,
      'fileSize': fileSize,
      'thumbnailUrl': thumbnailUrl,
      'metadata': metadata,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }
}