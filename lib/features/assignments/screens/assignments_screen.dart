import 'package:flutter/material.dart';
import '../../../core/models/assignment.dart';
import '../../../core/services/assignment_service.dart';
import '../widgets/assignment_list_view.dart';
import '../widgets/assignment_card.dart';
import '../widgets/assignment_create_dialog.dart';
import '../widgets/assignment_filters_dialog.dart';
import '../widgets/assignment_stats_card.dart';
import '../widgets/grading_dashboard.dart';

class AssignmentsScreen extends StatefulWidget {
  final String teacherId;

  const AssignmentsScreen({
    Key? key,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> with TickerProviderStateMixin {
  final AssignmentService _assignmentService = AssignmentService.instance;
  late TabController _tabController;

  List<Assignment> _assignments = [];
  List<Assignment> _filteredAssignments = [];
  Map<String, dynamic> _stats = {};

  // Filter states
  AssignmentType? _selectedType;
  AssignmentStatus? _selectedStatus;
  AssignmentPriority? _selectedPriority;
  String _searchQuery = '';

  bool _isLoading = true;
  int _currentViewIndex = 0; // 0: All, 1: Active, 2: Grading, 3: Completed

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
      final assignments = await _assignmentService.getAssignmentsByTeacher(widget.teacherId);
      final stats = await _assignmentService.getAssignmentStats(widget.teacherId);

      if (mounted) {
        setState(() {
          _assignments = assignments;
          _filteredAssignments = assignments;
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des devoirs : $e')),
        );
      }
    }
  }

  Future<void> _createSampleData() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Création d\'exemples de données de devoirs...'),
          ],
        ),
      ),
    );

    try {
      final success = await _assignmentService.createSampleAssignmentData(widget.teacherId);

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Exemples de données de devoirs créés avec succès !')),
          );
          await _loadData(); // Reload data
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Échec de la création des exemples de données')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création des exemples de données : $e')),
        );
      }
    }
  }

  Future<void> _applyFilters() async {
    setState(() => _isLoading = true);

    try {
      List<Assignment> filtered = List.from(_assignments);

      if (_selectedType != null) {
        filtered = filtered.where((a) => a.type == _selectedType).toList();
      }

      if (_selectedStatus != null) {
        filtered = filtered.where((a) => a.status == _selectedStatus).toList();
      }

      if (_selectedPriority != null) {
        filtered = filtered.where((a) => a.priority == _selectedPriority).toList();
      }

      if (_searchQuery.isNotEmpty) {
        filtered = filtered.where((a) =>
          a.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (a.description?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          (a.courseName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          a.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()))
        ).toList();
      }

      if (mounted) {
        setState(() {
          _filteredAssignments = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du filtrage des devoirs : $e')),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedType = null;
      _selectedStatus = null;
      _selectedPriority = null;
      _searchQuery = '';
      _filteredAssignments = _assignments;
    });
  }

  void _showFiltersDialog() {
    showDialog(
      context: context,
      builder: (context) => AssignmentFiltersDialog(
        selectedType: _selectedType,
        selectedStatus: _selectedStatus,
        selectedPriority: _selectedPriority,
        onFiltersChanged: (filters) {
          setState(() {
            _selectedType = filters['type'];
            _selectedStatus = filters['status'];
            _selectedPriority = filters['priority'];
          });
          _applyFilters();
        },
      ),
    );
  }

  void _showCreateAssignmentDialog() {
    showDialog(
      context: context,
      builder: (context) => AssignmentCreateDialog(
        teacherId: widget.teacherId,
        onAssignmentCreated: (assignment) async {
          try {
            await _assignmentService.createAssignment(assignment);
            if (mounted) {
              _loadData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Devoir "${assignment.title}" créé avec succès')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la création du devoir : $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showAssignmentDetails(Assignment assignment) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 600,
          height: 700,
          padding: const EdgeInsets.all(24),
          child: AssignmentCard(
            assignment: assignment,
            isDetailed: true,
            onEdit: () {
              Navigator.of(context).pop();
              _showEditAssignmentDialog(assignment);
            },
            onDelete: () {
              Navigator.of(context).pop();
              _deleteAssignment(assignment);
            },
            onViewSubmissions: () {
              Navigator.of(context).pop();
              _showSubmissions(assignment);
            },
          ),
        ),
      ),
    );
  }

  void _showEditAssignmentDialog(Assignment assignment) {
    showDialog(
      context: context,
      builder: (context) => AssignmentCreateDialog(
        teacherId: widget.teacherId,
        assignment: assignment,
        onAssignmentCreated: (updatedAssignment) async {
          try {
            await _assignmentService.updateAssignment(updatedAssignment);
            if (mounted) {
              _loadData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Devoir "${updatedAssignment.title}" mis à jour avec succès')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la mise à jour du devoir : $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _deleteAssignment(Assignment assignment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le Devoir'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${assignment.title}" ? Cette action ne peut pas être annulée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                await _assignmentService.deleteAssignment(assignment.id);
                if (mounted) {
                  _loadData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Devoir "${assignment.title}" supprimé avec succès')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la suppression du devoir : $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showSubmissions(Assignment assignment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GradingDashboard(
          assignment: assignment,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  List<Assignment> _getFilteredAssignments() {
    switch (_currentViewIndex) {
      case 0: // All
        return _filteredAssignments;
      case 1: // Active
        return _filteredAssignments.where((a) =>
          a.status == AssignmentStatus.published || a.status == AssignmentStatus.active
        ).toList();
      case 2: // Needs Grading
        return _filteredAssignments.where((a) =>
          a.status == AssignmentStatus.grading
        ).toList();
      case 3: // Completed
        return _filteredAssignments.where((a) =>
          a.status == AssignmentStatus.completed || a.status == AssignmentStatus.graded
        ).toList();
      default:
        return _filteredAssignments;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Devoirs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualiser',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFiltersDialog,
            tooltip: 'Filtres',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'sample_data':
                  _createSampleData();
                  break;
                case 'filters':
                  _showFiltersDialog();
                  break;
                case 'clear':
                  _clearFilters();
                  break;
                case 'export':
                  // TODO: Implement export functionality
                  break;
                case 'import':
                  // TODO: Implement import functionality
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.add_circle, color: Colors.green),
                  title: Text('Créer des Exemples de Données'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'filters',
                child: ListTile(
                  leading: Icon(Icons.tune),
                  title: Text('Filtres Avancés'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.clear),
                  title: Text('Effacer les Filtres'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Exporter les Devoirs'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: ListTile(
                  leading: Icon(Icons.upload),
                  title: Text('Importer les Devoirs'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          onTap: (index) => setState(() => _currentViewIndex = index),
          tabs: const [
            Tab(icon: Icon(Icons.assignment), text: 'Tous'),
            Tab(icon: Icon(Icons.play_circle), text: 'Actifs'),
            Tab(icon: Icon(Icons.grading), text: 'Notation'),
            Tab(icon: Icon(Icons.check_circle), text: 'Terminés'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Stats overview
          AssignmentStatsCard(stats: _stats),

          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher des devoirs...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _applyFilters();
              },
            ),
          ),

          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAssignmentsList(0),
                _buildAssignmentsList(1),
                _buildAssignmentsList(2),
                _buildAssignmentsList(3),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateAssignmentDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau Devoir'),
      ),
    );
  }

  Widget _buildAssignmentsList(int viewIndex) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final assignments = _getFilteredAssignments();

    if (assignments.isEmpty) {
      return _buildEmptyState(viewIndex);
    }

    return AssignmentListView(
      assignments: assignments,
      onAssignmentTap: _showAssignmentDetails,
      onEdit: _showEditAssignmentDialog,
      onDelete: _deleteAssignment,
      onViewSubmissions: _showSubmissions,
    );
  }

  Widget _buildEmptyState(int viewIndex) {
    String title;
    String subtitle;
    IconData icon;

    switch (viewIndex) {
      case 0:
        title = 'Aucun devoir trouvé';
        subtitle = 'Créez votre premier devoir pour commencer';
        icon = Icons.assignment;
        break;
      case 1:
        title = 'Aucun devoir actif';
        subtitle = 'Publiez des devoirs pour les rendre actifs';
        icon = Icons.play_circle;
        break;
      case 2:
        title = 'Aucun devoir à noter';
        subtitle = 'Toutes les notes sont à jour !';
        icon = Icons.grading;
        break;
      case 3:
        title = 'Aucun devoir terminé';
        subtitle = 'Les devoirs terminés apparaîtront ici';
        icon = Icons.check_circle;
        break;
      default:
        title = 'Aucun devoir';
        subtitle = 'Commencez par créer un devoir';
        icon = Icons.assignment;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (viewIndex == 0) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showCreateAssignmentDialog,
              icon: const Icon(Icons.add),
              label: const Text('Créer un Devoir'),
            ),
          ],
        ],
      ),
    );
  }
}