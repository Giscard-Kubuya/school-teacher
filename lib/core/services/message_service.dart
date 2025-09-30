import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'database_service.dart';
import '../models/message.dart';
import '../models/student.dart';
import 'student_service.dart';
import 'course_service.dart';

class MessageService {
  static final MessageService _instance = MessageService._internal();
  factory MessageService() => _instance;
  MessageService._internal();

  static MessageService get instance => _instance;

  final DatabaseService _db = DatabaseService.instance;
  final StudentService _studentService = StudentService.instance;
  final CourseService _courseService = CourseService.instance;

  // Stream controllers for real-time updates
  final StreamController<List<Chat>> _chatsController =
      StreamController<List<Chat>>.broadcast();
  final StreamController<Message> _messageController =
      StreamController<Message>.broadcast();
  final StreamController<Map<String, int>> _unreadController =
      StreamController<Map<String, int>>.broadcast();

  // Streams
  Stream<List<Chat>> get chatsStream => _chatsController.stream;
  Stream<Message> get messageStream => _messageController.stream;
  Stream<Map<String, int>> get unreadCountStream => _unreadController.stream;

  // Initialize service - Tables are now managed by DatabaseService
  Future<void> initialize() async {
    // Tables are now managed by DatabaseService using centralized schema
    // No need to create tables here - they're created automatically
  }

  // Chat Management
  Future<List<Chat>> getChatsByUser(String userId) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'chats',
      where: 'participants LIKE ? AND is_archived = ?',
      whereArgs: ['%$userId%', 0],
      orderBy: 'is_pinned DESC, updated_at DESC',
    );

    final chats = maps.map((map) => Chat.fromMap(_parseChatMap(map))).toList();
    _chatsController.add(chats);
    return chats;
  }

  Future<Chat?> getChatById(String chatId) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'chats',
      where: 'id = ?',
      whereArgs: [chatId],
    );

    if (maps.isEmpty) return null;
    return Chat.fromMap(_parseChatMap(maps.first));
  }

  Future<Chat> createChat({
    required String name,
    String? description,
    required ChatType type,
    String? courseId,
    required List<String> participants,
    required String createdBy,
    bool allowStudentMessages = true,
    bool allowFileSharing = true,
    bool allowPolls = false,
  }) async {
    final db = await _db.database;
    final chatId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();

    // Get participant details
    final participantDetails = <ChatParticipant>[];
    for (final participantId in participants) {
      final student = await _studentService.getStudentById(participantId);
      if (student != null) {
        participantDetails.add(ChatParticipant(
          userId: student.id,
          name: student.fullName,
          role: 'student',
          joinedAt: now,
        ));
      }
    }

    final chat = Chat(
      id: chatId,
      name: name,
      description: description,
      type: type,
      courseId: courseId,
      participants: participants,
      participantDetails: participantDetails,
      allowStudentMessages: allowStudentMessages,
      allowFileSharing: allowFileSharing,
      allowPolls: allowPolls,
      createdBy: createdBy,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert('chats', _chatToMap(chat));

    // Create system message for chat creation
    await _createSystemMessage(
      chatId: chatId,
      eventType: 'chat_created',
      content: 'Chat created',
      senderId: createdBy,
    );

    final chats = await getChatsByUser(createdBy);
    _chatsController.add(chats);

    return chat;
  }

  Future<Chat?> getDirectChat(String userId1, String userId2) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'chats',
      where: 'type = ? AND (participants LIKE ? AND participants LIKE ?)',
      whereArgs: [
        ChatType.direct.name,
        '%$userId1%',
        '%$userId2%',
      ],
    );

    if (maps.isEmpty) return null;
    return Chat.fromMap(_parseChatMap(maps.first));
  }

  Future<Chat> createDirectChat(String userId1, String userId2) async {
    // Check if direct chat already exists
    final existingChat = await getDirectChat(userId1, userId2);
    if (existingChat != null) return existingChat;

    // Get user names
    final student1 = await _studentService.getStudentById(userId1);
    final student2 = await _studentService.getStudentById(userId2);

    final chatName =
        '${student1?.fullName ?? 'User'} & ${student2?.fullName ?? 'User'}';

    return await createChat(
      name: chatName,
      type: ChatType.direct,
      participants: [userId1, userId2],
      createdBy: userId1,
    );
  }

  Future<List<Chat>> getCourseChannels(String courseId) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'chats',
      where: 'course_id = ? AND type = ?',
      whereArgs: [courseId, ChatType.course_channel.name],
      orderBy: 'name ASC',
    );

    return maps.map((map) => Chat.fromMap(_parseChatMap(map))).toList();
  }

  // Message Management
  Future<List<Message>> getMessages(String chatId,
      {int limit = 50, int offset = 0}) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'messages',
      where: 'chat_id = ? AND deleted_at IS NULL',
      whereArgs: [chatId],
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Message.fromMap(_parseMessageMap(map))).toList();
  }

  Future<Message> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String content,
    MessageType type = MessageType.text,
    MessagePriority priority = MessagePriority.normal,
    String? replyToMessageId,
    List<String>? attachments,
    List<String>? mentions,
    Map<String, dynamic>? metadata,
  }) async {
    final db = await _db.database;
    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();

    final message = Message(
      id: messageId,
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      content: content,
      type: type,
      status: MessageStatus.sent,
      priority: priority,
      replyToMessageId: replyToMessageId,
      attachments: attachments ?? [],
      mentions: mentions ?? [],
      metadata: metadata,
      createdAt: now,
    );

    await db.insert('messages', _messageToMap(message));

    // Update chat's last message and timestamp
    await db.update(
      'chats',
      {
        'updated_at': now.toIso8601String(),
        'last_message': message.toMap().toString(),
      },
      where: 'id = ?',
      whereArgs: [chatId],
    );

    // Increment unread count for other participants
    await _updateUnreadCounts(chatId, senderId);

    // Emit real-time updates
    _messageController.add(message);

    return message;
  }

  Future<void> markMessageAsRead(String messageId, String userId) async {
    final db = await _db.database;
    await db.update(
      'messages',
      {'read_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND sender_id != ?',
      whereArgs: [messageId, userId],
    );
  }

  Future<void> markChatAsRead(String chatId, String userId) async {
    final db = await _db.database;
    final now = DateTime.now();

    // Mark all unread messages in the chat as read
    await db.update(
      'messages',
      {'read_at': now.toIso8601String()},
      where: 'chat_id = ? AND sender_id != ? AND read_at IS NULL',
      whereArgs: [chatId, userId],
    );

    // Update chat's last read timestamp
    await db.update(
      'chats',
      {
        'last_read_at': now.toIso8601String(),
        'unread_count': 0,
      },
      where: 'id = ?',
      whereArgs: [chatId],
    );

    // Update unread counts
    await _updateUnreadCounts(chatId, userId);
  }

  Future<Message> editMessage(String messageId, String newContent) async {
    final db = await _db.database;
    final now = DateTime.now();

    await db.update(
      'messages',
      {
        'content': newContent,
        'updated_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [messageId],
    );

    final updatedMaps = await db.query(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );

    final message = Message.fromMap(_parseMessageMap(updatedMaps.first));
    _messageController.add(message);

    return message;
  }

  Future<void> deleteMessage(String messageId) async {
    final db = await _db.database;
    await db.update(
      'messages',
      {'deleted_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  Future<void> addReaction(
      String messageId, String emoji, String userId) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );

    if (maps.isNotEmpty) {
      final message = Message.fromMap(_parseMessageMap(maps.first));
      final reactions = List<String>.from(message.reactions);

      if (!reactions.contains(emoji)) {
        reactions.add(emoji);

        await db.update(
          'messages',
          {'reactions': reactions.join(',')},
          where: 'id = ?',
          whereArgs: [messageId],
        );
      }
    }
  }

  // Search functionality
  Future<List<Message>> searchMessages(String query, {String? chatId}) async {
    final db = await _db.database;
    String whereClause = 'content LIKE ? AND deleted_at IS NULL';
    List<dynamic> whereArgs = ['%$query%'];

    if (chatId != null) {
      whereClause += ' AND chat_id = ?';
      whereArgs.add(chatId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'messages',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
      limit: 100,
    );

    return maps.map((map) => Message.fromMap(_parseMessageMap(map))).toList();
  }

  // Poll functionality
  Future<Message> createPoll({
    required String chatId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String question,
    required List<String> options,
    bool allowMultipleVotes = false,
    DateTime? expiresAt,
  }) async {
    final pollOptions = options.asMap().entries.map((entry) {
      return PollOption(
        id: entry.key.toString(),
        text: entry.value,
      );
    }).toList();

    return await sendMessage(
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      content: question,
      type: MessageType.poll,
      metadata: {
        'pollOptions': pollOptions.map((p) => p.toMap()).toList(),
        'allowMultipleVotes': allowMultipleVotes,
        'pollExpiresAt': expiresAt?.toIso8601String(),
      },
    );
  }

  Future<void> votePoll(
      String messageId, String optionId, String userId) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );

    if (maps.isNotEmpty) {
      final message = Message.fromMap(_parseMessageMap(maps.first));
      if (message.isPoll && message.pollOptions != null) {
        final updatedOptions = message.pollOptions!.map((option) {
          if (option.id == optionId) {
            final voters = List<String>.from(option.voters);
            if (!voters.contains(userId)) {
              voters.add(userId);
              return PollOption(
                id: option.id,
                text: option.text,
                votes: option.votes + 1,
                voters: voters,
              );
            }
          }
          return option;
        }).toList();

        await db.update(
          'messages',
          {
            'metadata': {
              ...message.metadata ?? {},
              'pollOptions': updatedOptions.map((p) => p.toMap()).toList(),
            }.toString(),
          },
          where: 'id = ?',
          whereArgs: [messageId],
        );
      }
    }
  }

  // System messages
  Future<Message> _createSystemMessage({
    required String chatId,
    required String eventType,
    required String content,
    required String senderId,
    Map<String, dynamic>? eventData,
  }) async {
    return await sendMessage(
      chatId: chatId,
      senderId: senderId,
      senderName: 'System',
      senderRole: 'system',
      content: content,
      type: MessageType.system,
      metadata: {
        'systemEventType': eventType,
        'systemEventData': eventData,
      },
    );
  }

  // File attachments
  Future<MessageAttachment> addAttachment({
    required String messageId,
    required String fileName,
    required String fileUrl,
    required String mimeType,
    required int fileSize,
    String? thumbnailUrl,
    Map<String, dynamic>? metadata,
  }) async {
    final db = await _db.database;
    final attachmentId = DateTime.now().millisecondsSinceEpoch.toString();

    final attachment = MessageAttachment(
      id: attachmentId,
      messageId: messageId,
      fileName: fileName,
      fileUrl: fileUrl,
      mimeType: mimeType,
      fileSize: fileSize,
      thumbnailUrl: thumbnailUrl,
      metadata: metadata,
      uploadedAt: DateTime.now(),
    );

    await db.insert('message_attachments', attachment.toMap());
    return attachment;
  }

  Future<List<MessageAttachment>> getAttachments(String messageId) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'message_attachments',
      where: 'message_id = ?',
      whereArgs: [messageId],
    );

    return maps.map((map) => MessageAttachment.fromMap(map)).toList();
  }

  // Utility methods
  Future<void> _updateUnreadCounts(String chatId, String senderId) async {
    final db = await _db.database;

    // Get all participants in the chat
    final chatMaps = await db.query(
      'chats',
      where: 'id = ?',
      whereArgs: [chatId],
    );

    if (chatMaps.isNotEmpty) {
      final chat = Chat.fromMap(_parseChatMap(chatMaps.first));
      final unreadCounts = <String, int>{};

      for (final participantId in chat.participants) {
        if (participantId != senderId) {
          final unreadMessages = await db.query(
            'messages',
            where: 'chat_id = ? AND sender_id != ? AND read_at IS NULL',
            whereArgs: [chatId, participantId],
          );
          unreadCounts[participantId] = unreadMessages.length;
        }
      }

      _unreadController.add(unreadCounts);
    }
  }

  // Sample data creation
  Future<bool> createSampleData(String teacherId) async {
    try {
      // Create sample courses if they don't exist
      final courses = await _courseService.getCoursesByTeacher(teacherId);
      if (courses.isEmpty) {
        await _courseService.createSampleData(teacherId);
      }

      // Create sample students if they don't exist
      final students = await _studentService.getStudentsByTeacher(teacherId);
      if (students.isEmpty) {
        await _studentService.createSampleData();
      }

      final updatedCourses =
          await _courseService.getCoursesByTeacher(teacherId);
      final updatedStudents =
          await _studentService.getStudentsByTeacher(teacherId);

      // Create course channels
      for (final course in updatedCourses.take(3)) {
        final chatId = await createChat(
          name: '${course.courseCode} - General',
          description: 'General discussion for ${course.courseName}',
          type: ChatType.course_channel,
          courseId: course.id,
          participants: [
            teacherId,
            ...updatedStudents.take(10).map((s) => s.id)
          ],
          createdBy: teacherId,
          allowPolls: true,
        );

        // Add sample messages
        await _createSampleMessages(
            chatId.id, teacherId, updatedStudents.take(5).toList());
      }

      // Create announcement channel
      final announcementChat = await createChat(
        name: 'Announcements',
        description: 'Important announcements and updates',
        type: ChatType.announcement_channel,
        participants: [teacherId, ...updatedStudents.take(15).map((s) => s.id)],
        createdBy: teacherId,
        allowStudentMessages: false,
      );

      await sendMessage(
        chatId: announcementChat.id,
        senderId: teacherId,
        senderName: 'Professor Johnson',
        senderRole: 'teacher',
        content:
            'Welcome to the new semester! Please check the course syllabus and upcoming assignments.',
        type: MessageType.announcement,
        priority: MessagePriority.high,
      );

      // Create help desk
      final helpDeskChat = await createChat(
        name: 'Help Desk',
        description: 'Get help with technical issues and questions',
        type: ChatType.help_desk,
        participants: [teacherId, ...updatedStudents.map((s) => s.id)],
        createdBy: teacherId,
      );

      await sendMessage(
        chatId: helpDeskChat.id,
        senderId: teacherId,
        senderName: 'Professor Johnson',
        senderRole: 'teacher',
        content:
            'This is your help desk channel. Feel free to ask any questions about the course, assignments, or technical issues.',
      );

      // Create some direct chats
      for (final student in updatedStudents.take(3)) {
        final directChat = await createDirectChat(teacherId, student.id);
        await sendMessage(
          chatId: directChat.id,
          senderId: student.id,
          senderName: student.fullName,
          senderRole: 'student',
          content:
              'Hello Professor! I have a question about the recent assignment.',
        );
      }

      return true;
    } catch (e) {
      debugPrint('Error creating sample message data: $e');
      return false;
    }
  }

  Future<void> _createSampleMessages(
      String chatId, String teacherId, List<Student> students) async {
    final sampleMessages = [
      {
        'sender': 'teacher',
        'content': 'Welcome to the course! Please introduce yourselves.',
        'type': MessageType.text,
      },
      {
        'sender': 'student',
        'content': 'Hi everyone! I\'m excited to be in this class.',
        'type': MessageType.text,
      },
      {
        'sender': 'teacher',
        'content':
            'Don\'t forget about the assignment due next week. Any questions?',
        'type': MessageType.text,
        'priority': MessagePriority.high,
      },
      {
        'sender': 'student',
        'content': 'Could you clarify the requirements for the research paper?',
        'type': MessageType.text,
      },
      {
        'sender': 'teacher',
        'content':
            'The paper should be 5-7 pages, APA format, with at least 5 scholarly sources.',
        'type': MessageType.text,
      },
    ];

    for (int i = 0; i < sampleMessages.length; i++) {
      final messageData = sampleMessages[i];
      final isTeacher = messageData['sender'] == 'teacher';
      final senderId = isTeacher ? teacherId : students[i % students.length].id;
      final senderName = isTeacher
          ? 'Professor Johnson'
          : students[i % students.length].fullName;
      final senderRole = isTeacher ? 'teacher' : 'student';

      await sendMessage(
        chatId: chatId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        content: messageData['content'] as String,
        type: messageData['type'] as MessageType,
        priority: messageData['priority'] as MessagePriority? ??
            MessagePriority.normal,
      );

      // Add small delay to create realistic timestamps
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  // Helper methods for data conversion
  Map<String, dynamic> _chatToMap(Chat chat) {
    final map = chat.toMap();
    return {
      'id': map['id'],
      'name': map['name'],
      'description': map['description'],
      'type': map['type'],
      'course_id': map['courseId'],
      'course_name': map['courseName'],
      'participants': (map['participants'] as List).join(','),
      'participant_details': map['participantDetails'].toString(),
      'avatar_url': map['avatarUrl'],
      'is_archived': map['isArchived'] ? 1 : 0,
      'is_muted': map['isMuted'] ? 1 : 0,
      'is_pinned': map['isPinned'] ? 1 : 0,
      'allow_student_messages': map['allowStudentMessages'] ? 1 : 0,
      'allow_file_sharing': map['allowFileSharing'] ? 1 : 0,
      'allow_polls': map['allowPolls'] ? 1 : 0,
      'is_read_only': map['isReadOnly'] ? 1 : 0,
      'require_moderation': map['requireModeration'] ? 1 : 0,
      'created_by': map['createdBy'],
      'created_at': map['createdAt'],
      'updated_at': map['updatedAt'],
      'last_message': map['lastMessage']?.toString(),
      'unread_count': map['unreadCount'],
      'last_read_at': map['lastReadAt'],
      'moderators': (map['moderators'] as List).join(','),
      'admins': (map['admins'] as List).join(','),
    };
  }

  Map<String, dynamic> _parseChatMap(Map<String, dynamic> dbMap) {
    return {
      'id': dbMap['id'],
      'name': dbMap['name'],
      'description': dbMap['description'],
      'type': dbMap['type'],
      'courseId': dbMap['course_id'],
      'courseName': dbMap['course_name'],
      'participants': dbMap['participants']?.split(',') ?? [],
      'participantDetails': [], // Would need to parse this properly
      'avatarUrl': dbMap['avatar_url'],
      'isArchived': dbMap['is_archived'] == 1,
      'isMuted': dbMap['is_muted'] == 1,
      'isPinned': dbMap['is_pinned'] == 1,
      'allowStudentMessages': dbMap['allow_student_messages'] == 1,
      'allowFileSharing': dbMap['allow_file_sharing'] == 1,
      'allowPolls': dbMap['allow_polls'] == 1,
      'isReadOnly': dbMap['is_read_only'] == 1,
      'requireModeration': dbMap['require_moderation'] == 1,
      'createdBy': dbMap['created_by'],
      'createdAt': dbMap['created_at'],
      'updatedAt': dbMap['updated_at'],
      'lastMessage': null, // Would need to parse this properly
      'unreadCount': dbMap['unread_count'],
      'lastReadAt': dbMap['last_read_at'],
      'moderators': dbMap['moderators']?.split(',') ?? [],
      'admins': dbMap['admins']?.split(',') ?? [],
    };
  }

  Map<String, dynamic> _messageToMap(Message message) {
    final map = message.toMap();
    return {
      'id': map['id'],
      'chat_id': map['chatId'],
      'sender_id': map['senderId'],
      'sender_name': map['senderName'],
      'sender_role': map['senderRole'],
      'content': map['content'],
      'type': map['type'],
      'status': map['status'],
      'priority': map['priority'],
      'reply_to_message_id': map['replyToMessageId'],
      'attachments': (map['attachments'] as List).join(','),
      'metadata': map['metadata']?.toString(),
      'mentions': (map['mentions'] as List).join(','),
      'reactions': (map['reactions'] as List).join(','),
      'created_at': map['createdAt'],
      'updated_at': map['updatedAt'],
      'read_at': map['readAt'],
      'deleted_at': map['deletedAt'],
      'link_url': map['linkUrl'],
      'link_title': map['linkTitle'],
      'link_description': map['linkDescription'],
      'thumbnail_url': map['thumbnailUrl'],
      'poll_options': map['pollOptions']?.toString(),
      'allow_multiple_votes': map['allowMultipleVotes'] == true ? 1 : 0,
      'poll_expires_at': map['pollExpiresAt'],
      'system_event_type': map['systemEventType'],
      'system_event_data': map['systemEventData']?.toString(),
      'thread_count': map['threadCount'],
      'last_thread_activity': map['lastThreadActivity'],
    };
  }

  Map<String, dynamic> _parseMessageMap(Map<String, dynamic> dbMap) {
    return {
      'id': dbMap['id'],
      'chatId': dbMap['chat_id'],
      'senderId': dbMap['sender_id'],
      'senderName': dbMap['sender_name'],
      'senderRole': dbMap['sender_role'],
      'content': dbMap['content'],
      'type': dbMap['type'],
      'status': dbMap['status'],
      'priority': dbMap['priority'],
      'replyToMessageId': dbMap['reply_to_message_id'],
      'attachments': dbMap['attachments']?.split(',') ?? [],
      'metadata': null, // Would need to parse this properly
      'mentions': dbMap['mentions']?.split(',') ?? [],
      'reactions': dbMap['reactions']?.split(',') ?? [],
      'createdAt': dbMap['created_at'],
      'updatedAt': dbMap['updated_at'],
      'readAt': dbMap['read_at'],
      'deletedAt': dbMap['deleted_at'],
      'linkUrl': dbMap['link_url'],
      'linkTitle': dbMap['link_title'],
      'linkDescription': dbMap['link_description'],
      'thumbnailUrl': dbMap['thumbnail_url'],
      'pollOptions': null, // Would need to parse this properly
      'allowMultipleVotes': dbMap['allow_multiple_votes'] == 1,
      'pollExpiresAt': dbMap['poll_expires_at'],
      'systemEventType': dbMap['system_event_type'],
      'systemEventData': null, // Would need to parse this properly
      'threadCount': dbMap['thread_count'],
      'lastThreadActivity': dbMap['last_thread_activity'],
    };
  }

  // Cleanup
  void dispose() {
    _chatsController.close();
    _messageController.close();
    _unreadController.close();
  }
}
