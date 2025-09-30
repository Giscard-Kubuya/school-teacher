import 'package:flutter/material.dart';
import '../../../core/models/message.dart';
import '../../../core/services/message_service.dart';
import 'message_bubble.dart';
import 'message_input_field.dart';
import 'chat_app_bar.dart';

class ChatConversationView extends StatefulWidget {
  final Chat chat;
  final String currentUserId;
  final VoidCallback? onBackPressed;

  const ChatConversationView({
    super.key,
    required this.chat,
    required this.currentUserId,
    this.onBackPressed,
  });

  @override
  State<ChatConversationView> createState() => _ChatConversationViewState();
}

class _ChatConversationViewState extends State<ChatConversationView> {
  final MessageService _messageService = MessageService.instance;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();

  List<Message> _messages = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  Message? _replyToMessage;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _markChatAsRead();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);

    try {
      final messages = await _messageService.getMessages(widget.chat.id);
      if (mounted) {
        setState(() {
          _messages = messages.reversed.toList(); // Reverse to show newest at bottom
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading messages: $e')),
        );
      }
    }
  }

  Future<void> _loadMoreMessages() async {
    if (_isLoadingMore || _messages.length < 50) return;

    setState(() => _isLoadingMore = true);

    try {
      final olderMessages = await _messageService.getMessages(
        widget.chat.id,
        offset: _messages.length,
      );

      if (mounted) {
        setState(() {
          _messages.insertAll(0, olderMessages.reversed);
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels <= 0 && !_isLoadingMore) {
      _loadMoreMessages();
    }
  }

  Future<void> _markChatAsRead() async {
    try {
      await _messageService.markChatAsRead(widget.chat.id, widget.currentUserId);
    } catch (e) {
      debugPrint('Error marking chat as read: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String content, {MessageType type = MessageType.text}) async {
    if (content.trim().isEmpty) return;

    try {
      final message = await _messageService.sendMessage(
        chatId: widget.chat.id,
        senderId: widget.currentUserId,
        senderName: 'You', // TODO: Get actual current user name
        senderRole: 'teacher',
        content: content.trim(),
        type: type,
        replyToMessageId: _replyToMessage?.id,
      );

      setState(() {
        _messages.add(message);
        _replyToMessage = null;
      });

      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending message: $e')),
      );
    }
  }

  void _setReplyToMessage(Message message) {
    setState(() => _replyToMessage = message);
  }

  void _cancelReply() {
    setState(() => _replyToMessage = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ChatAppBar(
        chat: widget.chat,
        currentUserId: widget.currentUserId,
        onBackPressed: widget.onBackPressed,
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildMessagesList(),
          ),
          if (_replyToMessage != null) _buildReplyPreview(),
          MessageInputField(
            controller: _messageController,
            onSendMessage: _sendMessage,
            chat: widget.chat,
            replyToMessage: _replyToMessage,
            onCancelReply: _cancelReply,
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messages.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _messages.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0 && _isLoadingMore) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final messageIndex = _isLoadingMore ? index - 1 : index;
        final message = _messages[messageIndex];
        final prevMessage = messageIndex > 0 ? _messages[messageIndex - 1] : null;
        final nextMessage = messageIndex < _messages.length - 1 ? _messages[messageIndex + 1] : null;

        final showAvatar = _shouldShowAvatar(message, nextMessage);
        final showTimestamp = _shouldShowTimestamp(message, prevMessage);

        return Column(
          children: [
            if (showTimestamp) _buildTimestampDivider(message.createdAt),
            MessageBubble(
              message: message,
              currentUserId: widget.currentUserId,
              showAvatar: showAvatar,
              onReply: () => _setReplyToMessage(message),
              onReact: (emoji) => _reactToMessage(message, emoji),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.chat.type.icon,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Start the conversation',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Send a message to begin chatting',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyPreview() {
    if (_replyToMessage == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.primary,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Replying to ${_replyToMessage!.senderName}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _replyToMessage!.content,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _cancelReply,
            icon: const Icon(Icons.close),
            iconSize: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildTimestampDivider(DateTime timestamp) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _formatDate(timestamp),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Divider(
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  bool _shouldShowAvatar(Message message, Message? nextMessage) {
    if (nextMessage == null) return true;
    if (nextMessage.senderId != message.senderId) return true;

    final timeDiff = nextMessage.createdAt.difference(message.createdAt);
    return timeDiff.inMinutes > 5;
  }

  bool _shouldShowTimestamp(Message message, Message? prevMessage) {
    if (prevMessage == null) return true;

    final prevDate = DateTime(
      prevMessage.createdAt.year,
      prevMessage.createdAt.month,
      prevMessage.createdAt.day,
    );
    final currentDate = DateTime(
      message.createdAt.year,
      message.createdAt.month,
      message.createdAt.day,
    );

    return !prevDate.isAtSameMomentAs(currentDate);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate.isAtSameMomentAs(today)) {
      return 'Today';
    } else if (messageDate.isAtSameMomentAs(yesterday)) {
      return 'Yesterday';
    } else {
      final difference = today.difference(messageDate).inDays;
      if (difference < 7) {
        final weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        return weekdays[date.weekday - 1];
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    }
  }

  Future<void> _reactToMessage(Message message, String emoji) async {
    try {
      await _messageService.addReaction(message.id, emoji, widget.currentUserId);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error adding reaction: $e')),
      );
    }
  }
}