import 'package:flutter/material.dart';
import '../../../core/models/message.dart';
import '../../../core/services/message_service.dart';

class ChatSearchDelegate extends SearchDelegate<Chat?> {
  final List<Chat> chats;
  final String currentUserId;
  final Function(Chat) onChatSelected;

  ChatSearchDelegate({
    required this.chats,
    required this.currentUserId,
    required this.onChatSelected,
  });

  @override
  String get searchFieldLabel => 'Search chats and messages...';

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
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return _buildRecentChats(context);
    }
    return _buildSearchResults(context);
  }

  Widget _buildRecentChats(BuildContext context) {
    final recentChats = chats
        .where((chat) => chat.lastMessage != null)
        .take(5)
        .toList();

    if (recentChats.isEmpty) {
      return const Center(
        child: Text('No recent chats'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Recent chats',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: recentChats.length,
            itemBuilder: (context, index) {
              final chat = recentChats[index];
              return _buildChatListTile(context, chat);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    if (query.isEmpty) {
      return _buildRecentChats(context);
    }

    final searchQuery = query.toLowerCase();
    final filteredChats = chats.where((chat) {
      final name = chat.getDisplayName(currentUserId).toLowerCase();
      final description = (chat.description ?? '').toLowerCase();
      return name.contains(searchQuery) || description.contains(searchQuery);
    }).toList();

    return FutureBuilder<List<Message>>(
      future: _searchMessages(searchQuery),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data ?? [];
        final hasChats = filteredChats.isNotEmpty;
        final hasMessages = messages.isNotEmpty;

        if (!hasChats && !hasMessages) {
          return _buildEmptyResults(context);
        }

        return CustomScrollView(
          slivers: [
            if (hasChats) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Chats (${filteredChats.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final chat = filteredChats[index];
                    return _buildChatListTile(context, chat);
                  },
                  childCount: filteredChats.length,
                ),
              ),
            ],
            if (hasMessages) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, hasChats ? 24 : 16, 16, 16),
                  child: Text(
                    'Messages (${messages.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final message = messages[index];
                    return _buildMessageListTile(context, message);
                  },
                  childCount: messages.length,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEmptyResults(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No results found',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching for a different term',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatListTile(BuildContext context, Chat chat) {
    final theme = Theme.of(context);
    final displayName = chat.getDisplayName(currentUserId);

    return ListTile(
      leading: _buildChatAvatar(chat),
      title: Text(
        displayName,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: chat.description != null
          ? Text(
              chat.description!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: _buildChatTypeChip(theme, chat),
      onTap: () {
        close(context, chat);
        onChatSelected(chat);
      },
    );
  }

  Widget _buildMessageListTile(BuildContext context, Message message) {
    final theme = Theme.of(context);
    Chat? foundChat;
    try {
      foundChat = chats.firstWhere((c) => c.id == message.chatId);
    } catch (e) {
      foundChat = null;
    }

    final chat = foundChat ?? Chat(
      id: '',
      name: 'Unknown Chat',
      type: ChatType.direct,
      participants: const [],
      createdBy: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return ListTile(
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: _getSenderColor(message).withValues(alpha: 0.1),
        child: Text(
          message.senderName.isNotEmpty ? message.senderName[0].toUpperCase() : '?',
          style: TextStyle(
            color: _getSenderColor(message),
            fontSize: 12,
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              chat.getDisplayName(currentUserId),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            _formatTime(message.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      subtitle: RichText(
        text: TextSpan(
          style: theme.textTheme.bodyMedium,
          children: _buildHighlightedText(
            '${message.senderName}: ${message.content}',
            query,
            theme,
          ),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () {
        close(context, chat);
        onChatSelected(chat);
      },
    );
  }

  Widget _buildChatAvatar(Chat chat) {
    if (chat.avatarUrl != null) {
      return CircleAvatar(
        radius: 20,
        backgroundImage: NetworkImage(chat.avatarUrl!),
      );
    }

    return CircleAvatar(
      radius: 20,
      backgroundColor: _getChatColor(chat).withValues(alpha: 0.1),
      child: Icon(
        chat.type.icon,
        color: _getChatColor(chat),
        size: 20,
      ),
    );
  }

  Widget _buildChatTypeChip(ThemeData theme, Chat chat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _getChatColor(chat).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        chat.type.displayName,
        style: theme.textTheme.bodySmall?.copyWith(
          color: _getChatColor(chat),
          fontSize: 10,
        ),
      ),
    );
  }

  List<TextSpan> _buildHighlightedText(String text, String highlight, ThemeData theme) {
    if (highlight.isEmpty) {
      return [TextSpan(text: text)];
    }

    final List<TextSpan> spans = [];
    final String lowerText = text.toLowerCase();
    final String lowerHighlight = highlight.toLowerCase();
    int start = 0;

    while (true) {
      final int index = lowerText.indexOf(lowerHighlight, start);
      if (index == -1) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }

      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index)));
      }

      spans.add(TextSpan(
        text: text.substring(index, index + highlight.length),
        style: TextStyle(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.3),
          color: theme.colorScheme.onSurface,
        ),
      ));

      start = index + highlight.length;
    }

    return spans;
  }

  Future<List<Message>> _searchMessages(String query) async {
    try {
      return await MessageService.instance.searchMessages(query);
    } catch (e) {
      debugPrint('Error searching messages: $e');
      return [];
    }
  }

  Color _getChatColor(Chat chat) {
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

  Color _getSenderColor(Message message) {
    final hash = message.senderName.hashCode;
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    return colors[hash.abs() % colors.length];
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.day}/${time.month}';
    }
  }
}