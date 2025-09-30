import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import 'message_service.dart';

class RealtimeMessageService {
  static final RealtimeMessageService _instance =
      RealtimeMessageService._internal();
  factory RealtimeMessageService() => _instance;
  RealtimeMessageService._internal();

  static RealtimeMessageService get instance => _instance;

  final MessageService _messageService = MessageService.instance;

  // WebSocket connection (simulated for now)
  Timer? _heartbeatTimer;
  bool _isConnected = false;
  String? _currentUserId;

  // Stream controllers for real-time features
  final StreamController<Message> _newMessageController =
      StreamController<Message>.broadcast();
  final StreamController<TypingIndicator> _typingController =
      StreamController<TypingIndicator>.broadcast();
  final StreamController<UserPresence> _presenceController =
      StreamController<UserPresence>.broadcast();
  final StreamController<MessageReaction> _reactionController =
      StreamController<MessageReaction>.broadcast();
  final StreamController<MessageStatus> _messageStatusController =
      StreamController<MessageStatus>.broadcast();

  // Typing indicators tracking
  final Map<String, Map<String, DateTime>> _typingUsers =
      {}; // chatId -> {userId: lastTypingTime}
  Timer? _typingCleanupTimer;

  // User presence tracking
  final Map<String, UserPresence> _userPresence = {};

  // Message delivery tracking
  final Map<String, MessageStatus> _messageStatuses = {};

  // Streams
  Stream<Message> get newMessageStream => _newMessageController.stream;
  Stream<TypingIndicator> get typingStream => _typingController.stream;
  Stream<UserPresence> get presenceStream => _presenceController.stream;
  Stream<MessageReaction> get reactionStream => _reactionController.stream;
  Stream<MessageStatus> get messageStatusStream =>
      _messageStatusController.stream;

  // Initialize the service
  Future<void> initialize(String userId) async {
    _currentUserId = userId;
    await _connect();
    _startTypingCleanup();
    _startHeartbeat();
  }

  // Simulated WebSocket connection
  Future<void> _connect() async {
    _isConnected = true;
    debugPrint('RealtimeMessageService: Connected to WebSocket');

    // Simulate initial presence update
    _updateUserPresence(_currentUserId!, UserPresenceStatus.online);

    // Listen to message service streams
    _messageService.messageStream.listen(_handleNewMessage);
  }

  void _handleNewMessage(Message message) {
    _newMessageController.add(message);

    // Update message status
    _updateMessageStatus(message.id, MessageStatus.delivered);

    // Simulate reading after a delay for non-current user messages
    if (message.senderId != _currentUserId) {
      Timer(const Duration(seconds: 2), () {
        _updateMessageStatus(message.id, MessageStatus.read);
      });
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_isConnected) {
        _sendHeartbeat();
      }
    });
  }

  void _sendHeartbeat() {
    if (_currentUserId != null) {
      _updateUserPresence(_currentUserId!, UserPresenceStatus.online);
    }
  }

  void _startTypingCleanup() {
    _typingCleanupTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _cleanupExpiredTyping();
    });
  }

  void _cleanupExpiredTyping() {
    final now = DateTime.now();
    final expiredChats = <String>[];

    _typingUsers.forEach((chatId, users) {
      final expiredUsers = <String>[];

      users.forEach((userId, lastTyping) {
        if (now.difference(lastTyping).inSeconds > 3) {
          expiredUsers.add(userId);
        }
      });

      for (final userId in expiredUsers) {
        users.remove(userId);
        _typingController.add(TypingIndicator(
          chatId: chatId,
          userId: userId,
          isTyping: false,
        ));
      }

      if (users.isEmpty) {
        expiredChats.add(chatId);
      }
    });

    for (final chatId in expiredChats) {
      _typingUsers.remove(chatId);
    }
  }

  // Typing indicators
  void startTyping(String chatId) {
    if (_currentUserId == null) return;

    _typingUsers.putIfAbsent(chatId, () => {});
    _typingUsers[chatId]![_currentUserId!] = DateTime.now();

    _typingController.add(TypingIndicator(
      chatId: chatId,
      userId: _currentUserId!,
      isTyping: true,
    ));

    // Simulate sending to other users
    _simulateTypingBroadcast(chatId, _currentUserId!, true);
  }

  void stopTyping(String chatId) {
    if (_currentUserId == null) return;

    _typingUsers[chatId]?.remove(_currentUserId!);
    if (_typingUsers[chatId]?.isEmpty == true) {
      _typingUsers.remove(chatId);
    }

    _typingController.add(TypingIndicator(
      chatId: chatId,
      userId: _currentUserId!,
      isTyping: false,
    ));

    // Simulate sending to other users
    _simulateTypingBroadcast(chatId, _currentUserId!, false);
  }

  void _simulateTypingBroadcast(String chatId, String userId, bool isTyping) {
    // In a real implementation, this would be sent via WebSocket
    Timer(const Duration(milliseconds: 100), () {
      if (userId != _currentUserId) {
        _typingController.add(TypingIndicator(
          chatId: chatId,
          userId: userId,
          isTyping: isTyping,
        ));
      }
    });
  }

  List<String> getTypingUsers(String chatId) {
    return _typingUsers[chatId]?.keys.toList() ?? [];
  }

  // User presence
  void _updateUserPresence(String userId, UserPresenceStatus status) {
    final presence = UserPresence(
      userId: userId,
      status: status,
      lastSeen: DateTime.now(),
    );

    _userPresence[userId] = presence;
    _presenceController.add(presence);
  }

  void setUserPresence(UserPresenceStatus status) {
    if (_currentUserId != null) {
      _updateUserPresence(_currentUserId!, status);
    }
  }

  UserPresence? getUserPresence(String userId) {
    return _userPresence[userId];
  }

  // Message reactions
  Future<void> addReaction(String messageId, String emoji) async {
    if (_currentUserId == null) return;

    try {
      await _messageService.addReaction(messageId, emoji, _currentUserId!);

      final reaction = MessageReaction(
        messageId: messageId,
        userId: _currentUserId!,
        emoji: emoji,
        timestamp: DateTime.now(),
      );

      _reactionController.add(reaction);
    } catch (e) {
      debugPrint('Error adding reaction: $e');
    }
  }

  Future<void> removeReaction(String messageId, String emoji) async {
    if (_currentUserId == null) return;

    // TODO: Implement reaction removal in MessageService
    final reaction = MessageReaction(
      messageId: messageId,
      userId: _currentUserId!,
      emoji: emoji,
      timestamp: DateTime.now(),
      isRemoved: true,
    );

    _reactionController.add(reaction);
  }

  // Message status tracking
  void _updateMessageStatus(String messageId, MessageStatus status) {
    _messageStatuses[messageId] = status;
    _messageStatusController.add(MessageStatusUpdate(
      messageId: messageId,
      status: status,
      timestamp: DateTime.now(),
    ));
  }

  MessageStatus? getMessageStatus(String messageId) {
    return _messageStatuses[messageId];
  }

  // Message delivery and read receipts
  Future<void> markMessageAsDelivered(String messageId) async {
    _updateMessageStatus(messageId, MessageStatus.delivered);
  }

  Future<void> markMessageAsRead(String messageId) async {
    if (_currentUserId != null) {
      await _messageService.markMessageAsRead(messageId, _currentUserId!);
      _updateMessageStatus(messageId, MessageStatus.read);
    }
  }

  // Connection management
  void reconnect() {
    if (!_isConnected && _currentUserId != null) {
      _connect();
    }
  }

  void disconnect() {
    _isConnected = false;
    if (_currentUserId != null) {
      _updateUserPresence(_currentUserId!, UserPresenceStatus.offline);
    }

    _heartbeatTimer?.cancel();
    _typingCleanupTimer?.cancel();

    debugPrint('RealtimeMessageService: Disconnected from WebSocket');
  }

  // Cleanup
  void dispose() {
    disconnect();
    _newMessageController.close();
    _typingController.close();
    _presenceController.close();
    _reactionController.close();
    _messageStatusController.close();
  }
}

// Supporting classes
class TypingIndicator {
  final String chatId;
  final String userId;
  final bool isTyping;
  final DateTime timestamp;

  TypingIndicator({
    required this.chatId,
    required this.userId,
    required this.isTyping,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

enum UserPresenceStatus {
  online,
  away,
  busy,
  offline,
}

class UserPresence {
  final String userId;
  final UserPresenceStatus status;
  final DateTime lastSeen;

  UserPresence({
    required this.userId,
    required this.status,
    required this.lastSeen,
  });

  bool get isOnline => status == UserPresenceStatus.online;

  String get displayStatus {
    switch (status) {
      case UserPresenceStatus.online:
        return 'Online';
      case UserPresenceStatus.away:
        return 'Away';
      case UserPresenceStatus.busy:
        return 'Busy';
      case UserPresenceStatus.offline:
        final now = DateTime.now();
        final difference = now.difference(lastSeen);

        if (difference.inMinutes < 1) {
          return 'Just now';
        } else if (difference.inHours < 1) {
          return '${difference.inMinutes}m ago';
        } else if (difference.inDays < 1) {
          return '${difference.inHours}h ago';
        } else if (difference.inDays < 7) {
          return '${difference.inDays}d ago';
        } else {
          return 'Long time ago';
        }
    }
  }
}

class MessageReaction {
  final String messageId;
  final String userId;
  final String emoji;
  final DateTime timestamp;
  final bool isRemoved;

  MessageReaction({
    required this.messageId,
    required this.userId,
    required this.emoji,
    required this.timestamp,
    this.isRemoved = false,
  });
}

class MessageStatusUpdate {
  final String messageId;
  final MessageStatus status;
  final DateTime timestamp;

  MessageStatusUpdate({
    required this.messageId,
    required this.status,
    required this.timestamp,
  });
}

// Real-time message widget mixin
mixin RealtimeMessageMixin<T extends StatefulWidget> on State<T> {
  final RealtimeMessageService _realtimeService =
      RealtimeMessageService.instance;

  late StreamSubscription<Message> _messageSubscription;
  late StreamSubscription<TypingIndicator> _typingSubscription;
  late StreamSubscription<UserPresence> _presenceSubscription;
  late StreamSubscription<MessageReaction> _reactionSubscription;
  late StreamSubscription<MessageStatusUpdate> _statusSubscription;

  void initializeRealtimeListeners() {
    _messageSubscription =
        _realtimeService.newMessageStream.listen(onNewMessage);
    _typingSubscription =
        _realtimeService.typingStream.listen(onTypingIndicator);
    _presenceSubscription =
        _realtimeService.presenceStream.listen(onUserPresenceUpdate);
    _reactionSubscription =
        _realtimeService.reactionStream.listen(onMessageReaction);
    _statusSubscription =
        _realtimeService.messageStatusStream.listen(onMessageStatusUpdate);
  }

  void disposeRealtimeListeners() {
    _messageSubscription.cancel();
    _typingSubscription.cancel();
    _presenceSubscription.cancel();
    _reactionSubscription.cancel();
    _statusSubscription.cancel();
  }

  // Override these methods in your widgets
  void onNewMessage(Message message) {}
  void onTypingIndicator(TypingIndicator indicator) {}
  void onUserPresenceUpdate(UserPresence presence) {}
  void onMessageReaction(MessageReaction reaction) {}
  void onMessageStatusUpdate(MessageStatusUpdate statusUpdate) {}
}
