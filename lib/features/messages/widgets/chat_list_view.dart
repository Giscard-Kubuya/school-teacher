import 'package:flutter/material.dart';
import '../../../core/models/message.dart';

class ChatListView extends StatelessWidget {
  final List<Chat> chats;
  final String currentUserId;
  final Function(Chat) onChatSelected;
  final String searchQuery;

  const ChatListView({
    super.key,
    required this.chats,
    required this.currentUserId,
    required this.onChatSelected,
    this.searchQuery = '',
  });

  @override
  Widget build(BuildContext context) {
    final filteredChats = _filterChats();

    if (filteredChats.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: filteredChats.length,
      itemBuilder: (context, index) {
        final chat = filteredChats[index];
        return ChatListItem(
          chat: chat,
          currentUserId: currentUserId,
          onTap: () => onChatSelected(chat),
        );
      },
    );
  }

  List<Chat> _filterChats() {
    if (searchQuery.isEmpty) return chats;

    return chats.where((chat) {
      final name = chat.getDisplayName(currentUserId).toLowerCase();
      final description = (chat.description ?? '').toLowerCase();
      final lastMessage = (chat.lastMessage?.content ?? '').toLowerCase();
      final query = searchQuery.toLowerCase();

      return name.contains(query) ||
          description.contains(query) ||
          lastMessage.contains(query);
    }).toList();
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            searchQuery.isEmpty ? 'Aucune discussion encore' : 'Aucune discussion trouvée',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            searchQuery.isEmpty
                ? 'Démarrez une conversation avec vos étudiants'
                : 'Essayez un terme de recherche différent',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class ChatListItem extends StatelessWidget {
  final Chat chat;
  final String currentUserId;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.chat,
    required this.currentUserId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = chat.getDisplayName(currentUserId);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: _buildAvatar(theme),
        title: Row(
          children: [
            Expanded(
              child: Text(
                displayName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: chat.hasUnreadMessages ? FontWeight.w600 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (chat.isPinned)
              Icon(
                Icons.push_pin,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            if (chat.isMuted)
              Icon(
                Icons.volume_off,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (chat.lastMessage != null) ...[
              Text(
                _formatLastMessage(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: chat.hasUnreadMessages
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: chat.hasUnreadMessages ? FontWeight.w500 : FontWeight.normal,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
            ],
            Row(
              children: [
                _buildChatTypeChip(theme),
                const Spacer(),
                if (chat.lastMessage != null)
                  Text(
                    _formatTime(chat.lastMessage!.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (chat.hasUnreadMessages) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    if (chat.avatarUrl != null) {
      return CircleAvatar(
        radius: 24,
        backgroundImage: NetworkImage(chat.avatarUrl!),
      );
    }

    return CircleAvatar(
      radius: 24,
      backgroundColor: _getChatColor().withValues(alpha: 0.1),
      child: Icon(
        chat.type.icon,
        color: _getChatColor(),
        size: 20,
      ),
    );
  }

  Widget _buildChatTypeChip(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _getChatColor().withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        chat.type.displayName,
        style: theme.textTheme.bodySmall?.copyWith(
          color: _getChatColor(),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Color _getChatColor() {
    switch (chat.type) {
      case ChatType.direct:
        return const Color(0xFF64B5F6); // Light Blue
      case ChatType.course_channel:
        return const Color(0xFF81C784); // Light Green
      case ChatType.study_group:
        return const Color(0xFFBA68C8); // Light Purple
      case ChatType.announcement_channel:
        return const Color(0xFFFFB74D); // Light Orange
      case ChatType.help_desk:
        return const Color(0xFFE57373); // Light Red
    }
  }

  String _formatLastMessage() {
    final message = chat.lastMessage!;
    String prefix = '';

    if (message.senderId == currentUserId) {
      prefix = 'You: ';
    } else if (chat.isGroup) {
      prefix = '${message.senderName}: ';
    }

    String content = message.content;
    if (message.type != MessageType.text) {
      content = _getMessageTypeDescription(message.type);
    }

    return '$prefix$content';
  }

  String _getMessageTypeDescription(MessageType type) {
    switch (type) {
      case MessageType.image:
        return '📷 Photo';
      case MessageType.file:
        return '📎 Fichier';
      case MessageType.audio:
        return '🎵 Audio';
      case MessageType.video:
        return '🎥 Vidéo';
      case MessageType.link:
        return '🔗 Lien';
      case MessageType.announcement:
        return '📢 Annonce';
      case MessageType.poll:
        return '📊 Sondage';
      case MessageType.assignment_reminder:
        return '📝 Rappel de Devoir';
      case MessageType.grade_notification:
        return '🎓 Notification de Note';
      case MessageType.system:
        return '⚙️ Message Système';
      default:
        return 'Message';
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d';
    } else {
      return '${time.day}/${time.month}';
    }
  }
}