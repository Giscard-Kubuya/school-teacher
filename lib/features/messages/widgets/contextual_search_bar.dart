import 'package:flutter/material.dart';
import '../../../core/models/message.dart';

class ContextualSearchBar extends StatefulWidget {
  final List<Chat> chats;
  final List<Message> messages;
  final Function(Chat) onChatSelected;
  final Function(Message, Chat) onMessageSelected;
  final VoidCallback? onClose;

  const ContextualSearchBar({
    super.key,
    required this.chats,
    required this.messages,
    required this.onChatSelected,
    required this.onMessageSelected,
    this.onClose,
  });

  @override
  State<ContextualSearchBar> createState() => _ContextualSearchBarState();
}

class _ContextualSearchBarState extends State<ContextualSearchBar>
    with TickerProviderStateMixin {
  late TextEditingController _searchController;
  late FocusNode _focusNode;
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  List<Chat> _filteredChats = [];
  List<Message> _filteredMessages = [];
  String _currentQuery = '';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _focusNode = FocusNode();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
    _focusNode.requestFocus();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      _currentQuery = query;
      _isSearching = query.isNotEmpty;
    });

    if (query.isEmpty) {
      setState(() {
        _filteredChats = [];
        _filteredMessages = [];
      });
      return;
    }

    _performSearch(query);
  }

  void _performSearch(String query) {
    final chats = <Chat>[];
    final messages = <Message>[];

    // Search chats by name and participant names
    for (final chat in widget.chats) {
      final chatNameMatch = chat.name.toLowerCase().contains(query);
      final participantMatch = chat.participantDetails.any(
        (participant) => participant.name.toLowerCase().contains(query),
      );

      if (chatNameMatch || participantMatch) {
        chats.add(chat);
      }
    }

    // Search messages by content and sender name
    for (final message in widget.messages) {
      final contentMatch = message.content.toLowerCase().contains(query);
      final senderMatch = message.senderName.toLowerCase().contains(query);

      if (contentMatch || senderMatch) {
        messages.add(message);
      }
    }

    setState(() {
      _filteredChats = chats;
      _filteredMessages = messages;
    });
  }

  void _closeSearch() {
    _animationController.reverse().then((_) {
      widget.onClose?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Search input bar
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: _closeSearch,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      focusNode: _focusNode,
                      decoration: InputDecoration(
                        hintText: 'Rechercher messages et discussions...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _currentQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  _focusNode.requestFocus();
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search results
            if (_isSearching)
              Expanded(
                child: _buildSearchResults(theme),
              )
            else
              Container(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.search,
                      size: 64,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Rechercher messages et discussions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tapez pour commencer la recherche...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(ThemeData theme) {
    final hasChats = _filteredChats.isNotEmpty;
    final hasMessages = _filteredMessages.isNotEmpty;
    final hasResults = hasChats || hasMessages;

    if (!hasResults) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun résultat trouvé',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Essayez des mots-clés différents',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      children: [
        // Chat results section
        if (hasChats) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Discussions (${_filteredChats.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          ..._filteredChats.map((chat) => _buildChatResult(chat, theme)),
        ],

        // Message results section
        if (hasMessages) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(16, hasChats ? 24 : 16, 16, 8),
            child: Text(
              'Messages (${_filteredMessages.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          ..._filteredMessages.map((message) => _buildMessageResult(message, theme)),
        ],
      ],
    );
  }

  Widget _buildChatResult(Chat chat, ThemeData theme) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Text(
          chat.name.isNotEmpty ? chat.name[0].toUpperCase() : 'C',
          style: TextStyle(
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      ),
      title: Text(
        chat.name,
        style: theme.textTheme.titleMedium,
      ),
      subtitle: Text(
        '${chat.participants.length} participants',
        style: theme.textTheme.bodySmall,
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
      ),
      onTap: () {
        widget.onChatSelected(chat);
        _closeSearch();
      },
    );
  }

  Widget _buildMessageResult(Message message, ThemeData theme) {
    // Find the chat this message belongs to
    final chat = widget.chats.firstWhere(
      (c) => c.id == message.chatId,
      orElse: () => Chat(
        id: '',
        name: 'Unknown Chat',
        type: ChatType.direct,
        participants: [],
        createdBy: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        unreadCount: 0,
      ),
    );

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        radius: 20,
        child: Text(
          message.senderName.isNotEmpty ? message.senderName[0].toUpperCase() : 'M',
          style: TextStyle(
            color: theme.colorScheme.onSecondaryContainer,
            fontSize: 14,
          ),
        ),
      ),
      title: Text(
        message.senderName,
        style: theme.textTheme.bodyLarge,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.content,
            style: theme.textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'dans ${chat.name}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
      trailing: Text(
        _formatTime(message.createdAt),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
      onTap: () {
        widget.onMessageSelected(message, chat);
        _closeSearch();
      },
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    } else {
      return 'now';
    }
  }
}

// Search overlay wrapper
class SearchOverlay extends StatelessWidget {
  final Widget child;
  final bool isVisible;
  final VoidCallback? onClose;

  const SearchOverlay({
    super.key,
    required this.child,
    required this.isVisible,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    return Positioned.fill(
      child: GestureDetector(
        onTap: onClose,
        child: Container(
          color: Colors.black.withValues(alpha: 0.3),
          child: GestureDetector(
            onTap: () {}, // Prevent tap through
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}