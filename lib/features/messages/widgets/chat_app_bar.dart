import 'package:flutter/material.dart';
import '../../../core/models/message.dart';

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Chat chat;
  final String currentUserId;
  final VoidCallback? onBackPressed;

  const ChatAppBar({
    super.key,
    required this.chat,
    required this.currentUserId,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = chat.getDisplayName(currentUserId);
    final isLargeScreen = MediaQuery.of(context).size.width > 800;

    return AppBar(
      leading: onBackPressed != null
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: onBackPressed,
            )
          : null,
      title: Row(
        children: [
          _buildAvatar(theme),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                _buildSubtitle(theme),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (chat.type == ChatType.direct) ...[
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () => _startVideoCall(context),
            tooltip: 'Video call',
          ),
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => _startAudioCall(context),
            tooltip: 'Audio call',
          ),
        ],
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () => _showSearchInChat(context),
          tooltip: 'Search in chat',
        ),
        if (!isLargeScreen)
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(context, value),
            itemBuilder: (context) => _buildMenuItems(),
          )
        else
          Row(
            children: [
              IconButton(
                icon: Icon(chat.isPinned ? Icons.push_pin : Icons.push_pin_outlined),
                onPressed: () => _togglePin(context),
                tooltip: chat.isPinned ? 'Unpin chat' : 'Pin chat',
              ),
              IconButton(
                icon: Icon(chat.isMuted ? Icons.volume_off : Icons.volume_up),
                onPressed: () => _toggleMute(context),
                tooltip: chat.isMuted ? 'Unmute chat' : 'Mute chat',
              ),
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showChatInfo(context),
                tooltip: 'Chat info',
              ),
            ],
          ),
      ],
      backgroundColor: theme.colorScheme.surface,
      elevation: 1,
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    if (chat.avatarUrl != null) {
      return CircleAvatar(
        radius: 20,
        backgroundImage: NetworkImage(chat.avatarUrl!),
      );
    }

    return CircleAvatar(
      radius: 20,
      backgroundColor: _getChatColor().withValues(alpha: 0.1),
      child: Icon(
        chat.type.icon,
        color: _getChatColor(),
        size: 20,
      ),
    );
  }

  Widget _buildSubtitle(ThemeData theme) {
    String subtitle = '';
    Color? subtitleColor;

    switch (chat.type) {
      case ChatType.direct:
        // TODO: Show online status for direct chats
        subtitle = 'Tap to view profile';
        break;
      case ChatType.course_channel:
        subtitle = '${chat.participants.length} participants • ${chat.courseName ?? 'Course'}';
        break;
      case ChatType.study_group:
        subtitle = '${chat.participants.length} members';
        break;
      case ChatType.announcement_channel:
        subtitle = 'Announcements only';
        subtitleColor = Colors.orange;
        break;
      case ChatType.help_desk:
        subtitle = 'Help & Support';
        break;
    }

    if (chat.isMuted) {
      subtitle += ' • Muted';
      subtitleColor = theme.colorScheme.onSurfaceVariant;
    }

    return Text(
      subtitle,
      style: theme.textTheme.bodySmall?.copyWith(
        color: subtitleColor ?? theme.colorScheme.onSurfaceVariant,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  List<PopupMenuEntry<String>> _buildMenuItems() {
    return [
      PopupMenuItem(
        value: 'pin',
        child: ListTile(
          leading: Icon(chat.isPinned ? Icons.push_pin : Icons.push_pin_outlined),
          title: Text(chat.isPinned ? 'Unpin chat' : 'Pin chat'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
      PopupMenuItem(
        value: 'mute',
        child: ListTile(
          leading: Icon(chat.isMuted ? Icons.volume_off : Icons.volume_up),
          title: Text(chat.isMuted ? 'Unmute chat' : 'Mute chat'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
      const PopupMenuDivider(),
      const PopupMenuItem(
        value: 'media',
        child: ListTile(
          leading: Icon(Icons.photo_library),
          title: Text('Media & Files'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
      if (chat.isGroup) ...[
        const PopupMenuItem(
          value: 'participants',
          child: ListTile(
            leading: Icon(Icons.group),
            title: Text('Participants'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (_canManageChat()) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'settings',
            child: ListTile(
              leading: Icon(Icons.settings),
              title: Text('Chat Settings'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ],
      const PopupMenuItem(
        value: 'info',
        child: ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Chat Info'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
      const PopupMenuDivider(),
      const PopupMenuItem(
        value: 'clear_chat',
        child: ListTile(
          leading: Icon(Icons.delete_sweep, color: Colors.orange),
          title: Text('Clear Chat', style: TextStyle(color: Colors.orange)),
          contentPadding: EdgeInsets.zero,
        ),
      ),
      if (chat.type != ChatType.announcement_channel)
        const PopupMenuItem(
          value: 'leave_chat',
          child: ListTile(
            leading: Icon(Icons.exit_to_app, color: Colors.red),
            title: Text('Leave Chat', style: TextStyle(color: Colors.red)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
    ];
  }

  void _handleMenuAction(BuildContext context, String action) {
    switch (action) {
      case 'pin':
        _togglePin(context);
        break;
      case 'mute':
        _toggleMute(context);
        break;
      case 'media':
        _showMediaGallery(context);
        break;
      case 'participants':
        _showParticipants(context);
        break;
      case 'settings':
        _showChatSettings(context);
        break;
      case 'info':
        _showChatInfo(context);
        break;
      case 'clear_chat':
        _showClearChatDialog(context);
        break;
      case 'leave_chat':
        _showLeaveChatDialog(context);
        break;
    }
  }

  void _startVideoCall(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Video calling coming soon')),
    );
  }

  void _startAudioCall(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Audio calling coming soon')),
    );
  }

  void _showSearchInChat(BuildContext context) {
    showSearch(
      context: context,
      delegate: ChatMessageSearchDelegate(chatId: chat.id),
    );
  }

  void _togglePin(BuildContext context) {
    // TODO: Implement pin/unpin functionality
    final message = chat.isPinned ? 'Chat unpinned' : 'Chat pinned';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _toggleMute(BuildContext context) {
    // TODO: Implement mute/unmute functionality
    final message = chat.isMuted ? 'Chat unmuted' : 'Chat muted';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showMediaGallery(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatMediaGalleryScreen(chat: chat),
      ),
    );
  }

  void _showParticipants(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatParticipantsScreen(chat: chat),
      ),
    );
  }

  void _showChatSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatSettingsScreen(chat: chat),
      ),
    );
  }

  void _showChatInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ChatInfoBottomSheet(chat: chat),
    );
  }

  void _showClearChatDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text('Are you sure you want to clear all messages in this chat? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement clear chat functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Chat cleared')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showLeaveChatDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Chat'),
        content: Text('Are you sure you want to leave "${chat.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement leave chat functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Left chat')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  bool _canManageChat() {
    // TODO: Check if current user has management permissions
    return chat.admins.contains(currentUserId) || chat.moderators.contains(currentUserId);
  }

  Color _getChatColor() {
    switch (chat.type) {
      case ChatType.direct:
        return Colors.blue;
      case ChatType.course_channel:
        return Colors.green;
      case ChatType.study_group:
        return Colors.purple;
      case ChatType.announcement_channel:
        return Colors.orange;
      case ChatType.help_desk:
        return Colors.red;
    }
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

// Search delegate for searching messages within a chat
class ChatMessageSearchDelegate extends SearchDelegate<String> {
  final String chatId;

  ChatMessageSearchDelegate({required this.chatId});

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
          showSuggestions(context);
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    // TODO: Implement search results
    return const Center(
      child: Text('Search results will appear here'),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    // TODO: Implement search suggestions
    return const Center(
      child: Text('Start typing to search messages'),
    );
  }
}

// Placeholder screens - these would be implemented as separate files
class ChatMediaGalleryScreen extends StatelessWidget {
  final Chat chat;

  const ChatMediaGalleryScreen({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Media & Files')),
      body: const Center(child: Text('Media gallery coming soon')),
    );
  }
}

class ChatParticipantsScreen extends StatelessWidget {
  final Chat chat;

  const ChatParticipantsScreen({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Participants')),
      body: const Center(child: Text('Participants screen coming soon')),
    );
  }
}

class ChatSettingsScreen extends StatelessWidget {
  final Chat chat;

  const ChatSettingsScreen({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat Settings')),
      body: const Center(child: Text('Chat settings coming soon')),
    );
  }
}

class ChatInfoBottomSheet extends StatelessWidget {
  final Chat chat;

  const ChatInfoBottomSheet({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 8, bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: _getChatColor().withValues(alpha: 0.1),
                            child: Icon(
                              chat.type.icon,
                              color: _getChatColor(),
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            chat.name,
                            style: theme.textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          if (chat.description != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              chat.description!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildInfoSection(
                      theme,
                      'Chat Type',
                      chat.type.displayName,
                      Icons.category,
                    ),
                    if (chat.courseId != null)
                      _buildInfoSection(
                        theme,
                        'Course',
                        chat.courseName ?? 'Unknown Course',
                        Icons.school,
                      ),
                    _buildInfoSection(
                      theme,
                      'Participants',
                      '${chat.participants.length} members',
                      Icons.group,
                    ),
                    _buildInfoSection(
                      theme,
                      'Created',
                      _formatDate(chat.createdAt),
                      Icons.calendar_today,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    Text(
                      'Settings',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSettingsTile(
                      theme,
                      'Allow Student Messages',
                      chat.allowStudentMessages,
                      Icons.message,
                    ),
                    _buildSettingsTile(
                      theme,
                      'Allow File Sharing',
                      chat.allowFileSharing,
                      Icons.attach_file,
                    ),
                    _buildSettingsTile(
                      theme,
                      'Allow Polls',
                      chat.allowPolls,
                      Icons.poll,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoSection(ThemeData theme, String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(ThemeData theme, String title, bool value, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: Icon(
        value ? Icons.check_circle : Icons.cancel,
        color: value ? Colors.green : Colors.red,
      ),
      contentPadding: EdgeInsets.zero,
    );
  }

  Color _getChatColor() {
    switch (chat.type) {
      case ChatType.direct:
        return Colors.blue;
      case ChatType.course_channel:
        return Colors.green;
      case ChatType.study_group:
        return Colors.purple;
      case ChatType.announcement_channel:
        return Colors.orange;
      case ChatType.help_desk:
        return Colors.red;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays < 1) {
      return 'Today';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}