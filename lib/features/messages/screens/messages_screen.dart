import 'package:flutter/material.dart';
import '../../../core/models/message.dart';
import '../../../core/services/message_service.dart';
import '../widgets/chat_list_view.dart';
import '../widgets/chat_conversation_view.dart';
import '../widgets/create_chat_dialog.dart';
import '../widgets/chat_search_delegate.dart';
import '../widgets/contextual_search_bar.dart';

class MessagesScreen extends StatefulWidget {
  final String teacherId;

  const MessagesScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> with TickerProviderStateMixin {
  final MessageService _messageService = MessageService.instance;
  late TabController _tabController;

  List<Chat> _allChats = [];
  List<Chat> _directChats = [];
  List<Chat> _courseChannels = [];
  List<Chat> _groupChats = [];
  Chat? _selectedChat;
  bool _isLoading = true;
  bool _isSearching = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeService();
    _loadChats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeService() async {
    await _messageService.initialize();
  }

  Future<void> _loadChats() async {
    setState(() => _isLoading = true);

    try {
      final chats = await _messageService.getChatsByUser(widget.teacherId);

      if (mounted) {
        setState(() {
          _allChats = chats;
          _directChats = chats.where((c) => c.type == ChatType.direct).toList();
          _courseChannels = chats.where((c) => c.type == ChatType.course_channel || c.type == ChatType.announcement_channel).toList();
          _groupChats = chats.where((c) => c.type == ChatType.study_group || c.type == ChatType.help_desk).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des discussions: $e')),
        );
      }
    }
  }

  Future<void> _createSampleData() async {
    if (_allChats.isNotEmpty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Créer Données d\'Exemple'),
          content: const Text('Ceci ajoutera des données d\'exemple de discussion. Continuer?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Créer'),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Création des données d\'exemple...'),
            ],
          ),
        ),
      );

      final success = await _messageService.createSampleData(widget.teacherId);

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Données d\'exemple de discussion créées avec succès!')),
          );
          await _loadChats(); // Reload data
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to create sample data')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating sample data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;

    if (isLargeScreen) {
      return _buildDesktopLayout();
    } else {
      return _buildMobileLayout();
    }
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              // Chat list sidebar
              Container(
                width: 350,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    right: BorderSide(
                      color: Theme.of(context).dividerColor,
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    _buildChatListHeader(),
                    _buildTabBar(),
                    Expanded(child: _buildChatList()),
                  ],
                ),
              ),
              // Chat conversation
              Expanded(
                child: _selectedChat != null
                    ? ChatConversationView(
                        chat: _selectedChat!,
                        currentUserId: widget.teacherId,
                        onBackPressed: () => setState(() => _selectedChat = null),
                      )
                    : _buildEmptyConversation(),
              ),
            ],
          ),
          // Contextual search overlay
          if (_isSearching)
            SearchOverlay(
              isVisible: _isSearching,
              onClose: _closeSearch,
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                child: ContextualSearchBar(
                  chats: _allChats,
                  messages: [], // TODO: Add all messages from all chats
                  onChatSelected: _onChatSelected,
                  onMessageSelected: _onMessageSelected,
                  onClose: _closeSearch,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    if (_selectedChat != null) {
      return ChatConversationView(
        chat: _selectedChat!,
        currentUserId: widget.teacherId,
        onBackPressed: () => setState(() => _selectedChat = null),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearch(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadChats,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'new_chat':
                  _showCreateChatDialog();
                  break;
                case 'sample_data':
                  _createSampleData();
                  break;
                case 'settings':
                  _showChatSettings();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'new_chat',
                child: ListTile(
                  leading: Icon(Icons.add_comment),
                  title: Text('Nouvelle Discussion'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.data_usage),
                  title: Text('Create Sample Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings),
                  title: Text('Paramètres'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: _buildTabBar(),
      ),
      body: Stack(
        children: [
          _buildChatList(),
          // Contextual search overlay
          if (_isSearching)
            SearchOverlay(
              isVisible: _isSearching,
              onClose: _closeSearch,
              child: ContextualSearchBar(
                chats: _allChats,
                messages: [], // TODO: Add all messages from all chats
                onChatSelected: _onChatSelected,
                onMessageSelected: _onMessageSelected,
                onClose: _closeSearch,
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateChatDialog,
        tooltip: 'New Chat',
        child: const Icon(Icons.add_comment),
      ),
    );
  }

  Widget _buildChatListHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Messages',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearch(),
            tooltip: 'Rechercher',
          ),
          IconButton(
            icon: const Icon(Icons.add_comment),
            onPressed: _showCreateChatDialog,
            tooltip: 'Nouvelle Discussion',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'sample_data':
                  _createSampleData();
                  break;
                case 'settings':
                  _showChatSettings();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.data_usage),
                  title: Text('Create Sample Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings),
                  title: Text('Paramètres'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildTabBar() {
    final theme = Theme.of(context);

    return TabBar(
      controller: _tabController,
      isScrollable: true,
      labelColor: theme.colorScheme.primary,
      unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
      indicatorColor: theme.colorScheme.primary,
      tabs: [
        Tab(
          icon: const Icon(Icons.chat_bubble_outline),
          text: 'Toutes (${_allChats.length})',
        ),
        Tab(
          icon: const Icon(Icons.person),
          text: 'Directes (${_directChats.length})',
        ),
        Tab(
          icon: const Icon(Icons.school),
          text: 'Cours (${_courseChannels.length})',
        ),
        Tab(
          icon: const Icon(Icons.group),
          text: 'Groupes (${_groupChats.length})',
        ),
      ],
    );
  }

  Widget _buildChatList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return TabBarView(
      controller: _tabController,
      children: [
        ChatListView(
          chats: _allChats,
          currentUserId: widget.teacherId,
          onChatSelected: (chat) => setState(() => _selectedChat = chat),
          searchQuery: _searchQuery,
        ),
        ChatListView(
          chats: _directChats,
          currentUserId: widget.teacherId,
          onChatSelected: (chat) => setState(() => _selectedChat = chat),
          searchQuery: _searchQuery,
        ),
        ChatListView(
          chats: _courseChannels,
          currentUserId: widget.teacherId,
          onChatSelected: (chat) => setState(() => _selectedChat = chat),
          searchQuery: _searchQuery,
        ),
        ChatListView(
          chats: _groupChats,
          currentUserId: widget.teacherId,
          onChatSelected: (chat) => setState(() => _selectedChat = chat),
          searchQuery: _searchQuery,
        ),
      ],
    );
  }

  Widget _buildEmptyConversation() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Sélectionnez une discussion pour commencer à échanger',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choisissez parmi vos conversations existantes ou démarrez-en une nouvelle',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showCreateChatDialog,
              icon: const Icon(Icons.add_comment),
              label: const Text('Démarrer Nouvelle Discussion'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSearch() {
    setState(() {
      _isSearching = true;
    });
  }

  void _closeSearch() {
    setState(() {
      _isSearching = false;
    });
  }

  void _onChatSelected(Chat chat) {
    setState(() {
      _selectedChat = chat;
      _isSearching = false;
    });
  }

  void _onMessageSelected(Message message, Chat chat) {
    setState(() {
      _selectedChat = chat;
      _isSearching = false;
    });
    // TODO: Navigate to specific message within the chat
  }

  void _showCreateChatDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateChatDialog(
        teacherId: widget.teacherId,
        onChatCreated: (chat) {
          setState(() => _selectedChat = chat);
          _loadChats();
        },
      ),
    );
  }

  void _showChatSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paramètres de discussion bientôt disponibles')),
    );
  }
}