import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import 'message_service.dart';

class ChatModerationService {
  static final ChatModerationService _instance =
      ChatModerationService._internal();
  factory ChatModerationService() => _instance;
  ChatModerationService._internal();

  static ChatModerationService get instance => _instance;

  final MessageService _messageService = MessageService.instance;

  // Moderation settings
  final Map<String, ChatModerationSettings> _chatSettings = {};

  // Blocked words and phrases
  final Set<String> _globalBlockedWords = {
    // Add inappropriate words here
    'spam', 'scam', 'inappropriate',
  };

  final Map<String, Set<String>> _chatBlockedWords = {};

  // User infractions tracking
  final Map<String, List<UserInfraction>> _userInfractions = {};

  // Stream controllers
  final StreamController<ModerationAction> _moderationActionController =
      StreamController<ModerationAction>.broadcast();
  final StreamController<UserInfraction> _infractionController =
      StreamController<UserInfraction>.broadcast();

  // Streams
  Stream<ModerationAction> get moderationActionStream =>
      _moderationActionController.stream;
  Stream<UserInfraction> get infractionStream => _infractionController.stream;

  // Auto-moderation rules
  static const int maxMessageLength = 2000;
  static const int maxMessagesPerMinute = 20;
  static const int maxCapsPercentage = 70;
  static const int maxConsecutiveMessages = 5;

  // Initialize moderation for a chat
  void initializeChatModeration(
      String chatId, ChatModerationSettings settings) {
    _chatSettings[chatId] = settings;
    _chatBlockedWords[chatId] = Set.from(settings.blockedWords);
  }

  // Moderate message before sending
  Future<ModerationResult> moderateMessage({
    required String chatId,
    required String userId,
    required String content,
    required MessageType type,
  }) async {
    final settings = _chatSettings[chatId];
    if (settings == null || !settings.enabled) {
      return ModerationResult(allowed: true);
    }

    final violations = <ModerationViolation>[];

    // Check message length
    if (content.length > maxMessageLength) {
      violations.add(ModerationViolation(
        type: ModerationViolationType.messageTooLong,
        description:
            'Message exceeds maximum length of $maxMessageLength characters',
      ));
    }

    // Check for blocked words
    if (settings.blockInappropriateContent) {
      final blockedWords = _findBlockedWords(chatId, content);
      if (blockedWords.isNotEmpty) {
        violations.add(ModerationViolation(
          type: ModerationViolationType.inappropriateContent,
          description:
              'Message contains blocked words: ${blockedWords.join(', ')}',
          blockedWords: blockedWords,
        ));
      }
    }

    // Check excessive caps
    if (settings.preventSpam) {
      final capsPercentage = _calculateCapsPercentage(content);
      if (capsPercentage > maxCapsPercentage) {
        violations.add(ModerationViolation(
          type: ModerationViolationType.excessiveCaps,
          description:
              'Message contains excessive capital letters (${capsPercentage.toStringAsFixed(1)}%)',
        ));
      }
    }

    // Check for spam (rate limiting)
    if (settings.preventSpam) {
      final isSpamming = await _checkSpamming(chatId, userId);
      if (isSpamming) {
        violations.add(ModerationViolation(
          type: ModerationViolationType.spamming,
          description: 'Too many messages sent in a short time',
        ));
      }
    }

    // Check consecutive messages
    if (settings.preventSpam) {
      final consecutiveCount =
          await _getConsecutiveMessageCount(chatId, userId);
      if (consecutiveCount >= maxConsecutiveMessages) {
        violations.add(ModerationViolation(
          type: ModerationViolationType.consecutiveMessages,
          description:
              'Too many consecutive messages without other users responding',
        ));
      }
    }

    // Determine action based on violations
    if (violations.isEmpty) {
      return ModerationResult(allowed: true);
    }

    final action = _determineAction(chatId, userId, violations);
    await _recordInfraction(chatId, userId, violations, action);

    return ModerationResult(
      allowed: action == ModerationActionType.allow,
      violations: violations,
      action: action,
      filteredContent: action == ModerationActionType.filter
          ? _filterContent(content, violations)
          : null,
    );
  }

  // Manual moderation actions
  Future<void> deleteMessage(
      String messageId, String moderatorId, String reason) async {
    try {
      await _messageService.deleteMessage(messageId);

      final action = ModerationAction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: ModerationActionType.delete,
        messageId: messageId,
        moderatorId: moderatorId,
        reason: reason,
        timestamp: DateTime.now(),
      );

      _moderationActionController.add(action);
    } catch (e) {
      debugPrint('Error deleting message: $e');
      rethrow;
    }
  }

  Future<void> muteUser(String chatId, String userId, String moderatorId,
      Duration duration, String reason) async {
    final action = ModerationAction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ModerationActionType.mute,
      chatId: chatId,
      userId: userId,
      moderatorId: moderatorId,
      reason: reason,
      duration: duration,
      timestamp: DateTime.now(),
    );

    // TODO: Implement actual user muting in database
    await _applyUserMute(chatId, userId, duration);

    _moderationActionController.add(action);

    // Record infraction
    await _recordInfraction(
        chatId,
        userId,
        [
          ModerationViolation(
            type: ModerationViolationType.manualAction,
            description: 'User muted by moderator: $reason',
          ),
        ],
        ModerationActionType.mute);
  }

  Future<void> banUser(
      String chatId, String userId, String moderatorId, String reason) async {
    final action = ModerationAction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ModerationActionType.ban,
      chatId: chatId,
      userId: userId,
      moderatorId: moderatorId,
      reason: reason,
      timestamp: DateTime.now(),
    );

    // TODO: Implement actual user banning in database
    await _applyUserBan(chatId, userId);

    _moderationActionController.add(action);

    // Record infraction
    await _recordInfraction(
        chatId,
        userId,
        [
          ModerationViolation(
            type: ModerationViolationType.manualAction,
            description: 'User banned by moderator: $reason',
          ),
        ],
        ModerationActionType.ban);
  }

  Future<void> warnUser(
      String chatId, String userId, String moderatorId, String reason) async {
    final action = ModerationAction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ModerationActionType.warn,
      chatId: chatId,
      userId: userId,
      moderatorId: moderatorId,
      reason: reason,
      timestamp: DateTime.now(),
    );

    _moderationActionController.add(action);

    // Record infraction
    await _recordInfraction(
        chatId,
        userId,
        [
          ModerationViolation(
            type: ModerationViolationType.manualAction,
            description: 'User warned by moderator: $reason',
          ),
        ],
        ModerationActionType.warn);
  }

  // Add custom blocked words for a chat
  void addBlockedWords(String chatId, List<String> words) {
    _chatBlockedWords.putIfAbsent(chatId, () => <String>{});
    _chatBlockedWords[chatId]!.addAll(words.map((w) => w.toLowerCase()));
  }

  // Remove blocked words from a chat
  void removeBlockedWords(String chatId, List<String> words) {
    final chatWords = _chatBlockedWords[chatId];
    if (chatWords != null) {
      for (final word in words) {
        chatWords.remove(word.toLowerCase());
      }
    }
  }

  // Get user infractions
  List<UserInfraction> getUserInfractions(String userId) {
    return _userInfractions[userId] ?? [];
  }

  // Get chat moderation settings
  ChatModerationSettings? getChatSettings(String chatId) {
    return _chatSettings[chatId];
  }

  // Update chat moderation settings
  void updateChatSettings(String chatId, ChatModerationSettings settings) {
    _chatSettings[chatId] = settings;
    _chatBlockedWords[chatId] = Set.from(settings.blockedWords);
  }

  // Check if user is muted
  Future<bool> isUserMuted(String chatId, String userId) async {
    // TODO: Check mute status from database
    return false;
  }

  // Check if user is banned
  Future<bool> isUserBanned(String chatId, String userId) async {
    // TODO: Check ban status from database
    return false;
  }

  // Private methods
  List<String> _findBlockedWords(String chatId, String content) {
    final blockedWords = <String>[];
    final words = content.toLowerCase().split(RegExp(r'\s+'));

    // Check global blocked words
    for (final word in words) {
      if (_globalBlockedWords.contains(word)) {
        blockedWords.add(word);
      }
    }

    // Check chat-specific blocked words
    final chatWords = _chatBlockedWords[chatId];
    if (chatWords != null) {
      for (final word in words) {
        if (chatWords.contains(word)) {
          blockedWords.add(word);
        }
      }
    }

    return blockedWords;
  }

  double _calculateCapsPercentage(String content) {
    if (content.isEmpty) return 0.0;

    final letters = content.replaceAll(RegExp(r'[^a-zA-Z]'), '');
    if (letters.isEmpty) return 0.0;

    final upperCase = letters.replaceAll(RegExp(r'[^A-Z]'), '');
    return (upperCase.length / letters.length) * 100;
  }

  Future<bool> _checkSpamming(String chatId, String userId) async {
    // TODO: Implement rate limiting check
    // Check how many messages the user sent in the last minute
    return false;
  }

  Future<int> _getConsecutiveMessageCount(String chatId, String userId) async {
    // TODO: Check consecutive message count from database
    return 0;
  }

  ModerationActionType _determineAction(
      String chatId, String userId, List<ModerationViolation> violations) {
    final settings = _chatSettings[chatId];
    if (settings == null) return ModerationActionType.allow;

    final userInfractions = getUserInfractions(userId);
    final recentInfractions = userInfractions
        .where((i) => DateTime.now().difference(i.timestamp).inDays < 7)
        .length;

    // Determine severity
    final hasSevereViolation = violations.any((v) =>
        v.type == ModerationViolationType.inappropriateContent ||
        v.type == ModerationViolationType.spamming);

    if (hasSevereViolation && recentInfractions >= 3) {
      return ModerationActionType.ban;
    } else if (hasSevereViolation && recentInfractions >= 1) {
      return ModerationActionType.mute;
    } else if (hasSevereViolation) {
      return ModerationActionType.block;
    } else if (violations
        .any((v) => v.type == ModerationViolationType.excessiveCaps)) {
      return ModerationActionType.filter;
    } else {
      return ModerationActionType.warn;
    }
  }

  String _filterContent(String content, List<ModerationViolation> violations) {
    String filtered = content;

    for (final violation in violations) {
      if (violation.type == ModerationViolationType.inappropriateContent &&
          violation.blockedWords != null) {
        for (final word in violation.blockedWords!) {
          filtered = filtered.replaceAll(
            RegExp(word, caseSensitive: false),
            '*' * word.length,
          );
        }
      } else if (violation.type == ModerationViolationType.excessiveCaps) {
        filtered = _convertToSentenceCase(filtered);
      }
    }

    return filtered;
  }

  String _convertToSentenceCase(String text) {
    if (text.isEmpty) return text;

    final sentences = text.split(RegExp(r'[.!?]+'));
    final result = <String>[];

    for (final sentence in sentences) {
      if (sentence.trim().isNotEmpty) {
        final trimmed = sentence.trim();
        final converted =
            trimmed[0].toUpperCase() + trimmed.substring(1).toLowerCase();
        result.add(converted);
      }
    }

    return result.join('. ');
  }

  Future<void> _recordInfraction(
    String chatId,
    String userId,
    List<ModerationViolation> violations,
    ModerationActionType action,
  ) async {
    final infraction = UserInfraction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      chatId: chatId,
      violations: violations,
      action: action,
      timestamp: DateTime.now(),
    );

    _userInfractions.putIfAbsent(userId, () => []);
    _userInfractions[userId]!.add(infraction);

    _infractionController.add(infraction);

    // TODO: Store in database
  }

  Future<void> _applyUserMute(
      String chatId, String userId, Duration duration) async {
    // TODO: Implement user mute in database
    debugPrint(
        'Muting user $userId in chat $chatId for ${duration.inMinutes} minutes');
  }

  Future<void> _applyUserBan(String chatId, String userId) async {
    // TODO: Implement user ban in database
    debugPrint('Banning user $userId from chat $chatId');
  }

  // Cleanup
  void dispose() {
    _moderationActionController.close();
    _infractionController.close();
  }
}

// Supporting classes
class ChatModerationSettings {
  final bool enabled;
  final bool blockInappropriateContent;
  final bool preventSpam;
  final bool requireApproval;
  final List<String> blockedWords;
  final List<String> allowedDomains;
  final int slowModeDelay; // seconds

  ChatModerationSettings({
    this.enabled = false,
    this.blockInappropriateContent = true,
    this.preventSpam = true,
    this.requireApproval = false,
    this.blockedWords = const [],
    this.allowedDomains = const [],
    this.slowModeDelay = 0,
  });
}

class ModerationResult {
  final bool allowed;
  final List<ModerationViolation> violations;
  final ModerationActionType? action;
  final String? filteredContent;

  ModerationResult({
    required this.allowed,
    this.violations = const [],
    this.action,
    this.filteredContent,
  });
}

enum ModerationViolationType {
  inappropriateContent,
  spamming,
  messageTooLong,
  excessiveCaps,
  consecutiveMessages,
  manualAction,
}

class ModerationViolation {
  final ModerationViolationType type;
  final String description;
  final List<String>? blockedWords;

  ModerationViolation({
    required this.type,
    required this.description,
    this.blockedWords,
  });
}

enum ModerationActionType {
  allow,
  warn,
  filter,
  block,
  mute,
  ban,
  delete,
}

class ModerationAction {
  final String id;
  final ModerationActionType type;
  final String? messageId;
  final String? chatId;
  final String? userId;
  final String moderatorId;
  final String reason;
  final Duration? duration;
  final DateTime timestamp;

  ModerationAction({
    required this.id,
    required this.type,
    this.messageId,
    this.chatId,
    this.userId,
    required this.moderatorId,
    required this.reason,
    this.duration,
    required this.timestamp,
  });
}

class UserInfraction {
  final String id;
  final String userId;
  final String chatId;
  final List<ModerationViolation> violations;
  final ModerationActionType action;
  final DateTime timestamp;

  UserInfraction({
    required this.id,
    required this.userId,
    required this.chatId,
    required this.violations,
    required this.action,
    required this.timestamp,
  });
}
