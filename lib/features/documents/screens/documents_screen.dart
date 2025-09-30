import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/services/document_service.dart';
import '../../../core/services/course_service.dart';
import '../widgets/document_list_view.dart';
import '../widgets/folder_list_view.dart';
import '../widgets/document_upload_dialog.dart';
import '../widgets/document_create_dialog.dart';
import '../widgets/folder_create_dialog.dart';

class DocumentsScreen extends StatefulWidget {
  final String teacherId;

  const DocumentsScreen({
    Key? key,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> with SingleTickerProviderStateMixin {
  final DocumentService _documentService = DocumentService.instance;
  final CourseService _courseService = CourseService.instance;

  late TabController _tabController;

  List<Document> _documents = [];
  List<DocumentFolder> _folders = [];
  List<Course> _courses = [];
  String? _currentFolderId;
  String? _selectedCourseId;
  DocumentType? _filterType;
  DocumentCategory? _filterCategory;
  PublicationStatus? _filterStatus;
  String _searchQuery = '';
  bool _isLoading = true;
  bool _showFolders = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final documents = await _documentService.getDocumentsByTeacher(
        widget.teacherId,
        folderId: _currentFolderId,
        courseId: _selectedCourseId,
        type: _filterType,
        category: _filterCategory,
        status: _filterStatus,
      );

      final folders = await _documentService.getFoldersByTeacher(
        widget.teacherId,
        parentFolderId: _currentFolderId,
      );

      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);

      if (mounted) {
        setState(() {
          _documents = documents;
          _folders = folders;
          _courses = courses;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des documents: $e')),
        );
      }
    }
  }

  void _showCreateDocumentDialog() {
    showDialog(
      context: context,
      builder: (context) => DocumentCreateDialog(
        teacherId: widget.teacherId,
        folderId: _currentFolderId,
        courses: _courses,
        onDocumentCreated: () {
          _loadData();
        },
      ),
    );
  }

  void _showUploadDocumentDialog() {
    showDialog(
      context: context,
      builder: (context) => DocumentUploadDialog(
        teacherId: widget.teacherId,
        folderId: _currentFolderId,
        courses: _courses,
        onDocumentUploaded: () {
          _loadData();
        },
      ),
    );
  }

  void _showCreateFolderDialog() {
    showDialog(
      context: context,
      builder: (context) => FolderCreateDialog(
        teacherId: widget.teacherId,
        parentFolderId: _currentFolderId,
        onFolderCreated: () {
          _loadData();
        },
      ),
    );
  }

  void _navigateToFolder(String folderId) {
    setState(() {
      _currentFolderId = folderId;
    });
    _loadData();
  }

  void _navigateBack() {
    if (_currentFolderId != null) {
      setState(() {
        _currentFolderId = null;
      });
      _loadData();
    }
  }

  void _toggleFolderView() {
    setState(() {
      _showFolders = !_showFolders;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Documents'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.folder), text: 'Tous les Documents'),
            Tab(icon: Icon(Icons.publish), text: 'Publiés'),
            Tab(icon: Icon(Icons.analytics), text: 'Analyses'),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_showFolders ? Icons.list : Icons.folder),
            onPressed: _toggleFolderView,
            tooltip: _showFolders ? 'Vue Liste' : 'Vue Dossiers',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'create':
                  _showCreateDocumentDialog();
                  break;
                case 'upload':
                  _showUploadDocumentDialog();
                  break;
                case 'folder':
                  _showCreateFolderDialog();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'create',
                child: ListTile(
                  leading: Icon(Icons.add),
                  title: Text('Créer Document'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'upload',
                child: ListTile(
                  leading: Icon(Icons.upload),
                  title: Text('Télécharger Document'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'folder',
                child: ListTile(
                  leading: Icon(Icons.create_new_folder),
                  title: Text('Créer Dossier'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Breadcrumb and filters
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Breadcrumb
                if (_currentFolderId != null)
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: _navigateBack,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Retour à la Racine'),
                      ),
                    ],
                  ),

                // Search and filters
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Rechercher des documents...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() => _searchQuery = value);
                          _loadData();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.filter_list),
                      onSelected: (value) {
                        // Handle filter selection
                        _loadData();
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'type',
                          child: Text('Filtrer par Type'),
                        ),
                        const PopupMenuItem(
                          value: 'category',
                          child: Text('Filtrer par Catégorie'),
                        ),
                        const PopupMenuItem(
                          value: 'course',
                          child: Text('Filtrer par Cours'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // All Documents tab
                _buildDocumentsView(),

                // Published Documents tab
                _buildPublishedDocumentsView(),

                // Analytics tab
                _buildAnalyticsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        slivers: [
          // Folders section
          if (_showFolders && _folders.isNotEmpty)
            SliverToBoxAdapter(
              child: FolderListView(
                folders: _folders,
                onFolderTap: _navigateToFolder,
                onFolderLongPress: (folder) {
                  // Show folder options
                },
              ),
            ),

          // Documents section
          SliverToBoxAdapter(
            child: DocumentListView(
              documents: _documents,
              courses: _courses,
              folders: _folders,
              onDocumentTap: (document) {
                // Navigate to document detail/edit
              },
              onDocumentLongPress: (document) {
                // Show document options
              },
              onRefresh: _loadData,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishedDocumentsView() {
    final publishedDocuments = _documents
        .where((doc) => doc.publicationStatus == PublicationStatus.published)
        .toList();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: DocumentListView(
        documents: publishedDocuments,
        courses: _courses,
        folders: _folders,
        onDocumentTap: (document) {
          // Navigate to document detail/edit
        },
        onDocumentLongPress: (document) {
          // Show document options
        },
        onRefresh: _loadData,
      ),
    );
  }

  Widget _buildAnalyticsView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Analyses des Documents',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Voir les statistiques et informations sur vos documents',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}