import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';
import '../../../core/services/grade_service.dart';
import '../widgets/grades_stats_card.dart';
import '../widgets/grade_list_view.dart';
import '../widgets/grade_book_view.dart';
import '../widgets/grade_entry_dialog.dart';
import '../widgets/grade_filters_dialog.dart';
import '../widgets/grade_analytics_view.dart';

class GradesScreen extends StatefulWidget {
  final String teacherId;

  const GradesScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> with TickerProviderStateMixin {
  final GradeService _gradeService = GradeService.instance;
  late TabController _tabController;

  List<Grade> _grades = [];
  List<Grade> _filteredGrades = [];
  GradeStatistics? _statistics;

  // Filter states
  GradeType? _selectedType;
  GradeStatus? _selectedStatus;
  String? _selectedCourse;
  String? _selectedStudent;
  String _searchQuery = '';

  bool _isLoading = true;
  int _currentViewIndex = 0; // 0: All, 1: Published, 2: Draft, 3: Analytics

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
      final grades = await _gradeService.getGradesByTeacher(widget.teacherId);
      final statistics = await _gradeService.getGradeStatistics(widget.teacherId);

      if (mounted) {
        setState(() {
          _grades = grades;
          _filteredGrades = grades;
          _statistics = statistics;
          _isLoading = false;
        });
        _applyCurrentTabFilter();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des notes: $e')),
        );
      }
    }
  }

  Future<void> _createSampleData() async {
    if (_grades.isNotEmpty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Créer des Données d\'Exemple'),
          content: const Text('Ceci ajoutera des données de notes d\'exemple. Continuer?'),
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

      final success = await _gradeService.createSampleGrades(widget.teacherId);

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Données de notes d\'exemple créées avec succès!')),
          );
          await _loadData(); // Reload data
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Échec de la création des données d\'exemple')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création des données d\'exemple: $e')),
        );
      }
    }
  }

  Future<void> _applyFilters() async {
    setState(() => _isLoading = true);

    try {
      List<Grade> filtered = await _gradeService.searchGrades(
        widget.teacherId,
        query: _searchQuery.isEmpty ? null : _searchQuery,
        type: _selectedType,
        status: _selectedStatus,
        courseId: _selectedCourse,
        studentId: _selectedStudent,
      );

      if (mounted) {
        setState(() {
          _filteredGrades = filtered;
          _isLoading = false;
        });
        _applyCurrentTabFilter();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'application des filtres: $e')),
        );
      }
    }
  }

  void _applyCurrentTabFilter() {
    List<Grade> filtered = List.from(_filteredGrades);

    switch (_currentViewIndex) {
      case 0: // All grades
        break;
      case 1: // Published grades
        filtered = filtered.where((g) => g.isPublished).toList();
        break;
      case 2: // Draft grades
        filtered = filtered.where((g) => g.status == GradeStatus.draft).toList();
        break;
      case 3: // Analytics - no filtering needed
        break;
    }

    setState(() {
      _filteredGrades = filtered;
    });
  }

  void _onTabChanged() {
    setState(() {
      _currentViewIndex = _tabController.index;
    });
    _applyCurrentTabFilter();
  }

  void _showGradeEntryDialog({Grade? grade}) {
    showDialog(
      context: context,
      builder: (context) => GradeEntryDialog(
        teacherId: widget.teacherId,
        grade: grade,
        onGradeSaved: (savedGrade) {
          _loadData();
        },
      ),
    );
  }

  void _showFiltersDialog() {
    showDialog(
      context: context,
      builder: (context) => GradeFiltersDialog(
        selectedType: _selectedType,
        selectedStatus: _selectedStatus,
        selectedCourse: _selectedCourse,
        selectedStudent: _selectedStudent,
        onFiltersChanged: (filters) {
          setState(() {
            _selectedType = filters['type'];
            _selectedStatus = filters['status'];
            _selectedCourse = filters['course'];
            _selectedStudent = filters['student'];
          });
          _applyFilters();
        },
      ),
    );
  }

  void _editGrade(Grade grade) {
    _showGradeEntryDialog(grade: grade);
  }

  void _deleteGrade(Grade grade) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la Note'),
        content: Text('Êtes-vous sûr de vouloir supprimer la note de ${grade.studentName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final success = await _gradeService.deleteGrade(grade.id);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Note supprimée avec succès')),
                );
                _loadData();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Échec de la suppression de la note')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _publishGrades(List<Grade> grades) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publier les Notes'),
        content: Text('Êtes-vous sûr de vouloir publier ${grades.length} note(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final gradeIds = grades.map((g) => g.id).toList();
              final success = await _gradeService.publishGrades(gradeIds);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${grades.length} note(s) publiée(s) avec succès')),
                );
                _loadData();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Échec de la publication des notes')),
                );
              }
            },
            child: const Text('Publier'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFiltersDialog,
            tooltip: 'Filtres',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualiser',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'add_grade':
                  _showGradeEntryDialog();
                  break;
                case 'grade_book':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => GradeBookView(teacherId: widget.teacherId),
                    ),
                  );
                  break;
                case 'import':
                  // TODO: Implement import functionality
                  break;
                case 'export':
                  // TODO: Implement export functionality
                  break;
                case 'sample_data':
                  _createSampleData();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'add_grade',
                child: ListTile(
                  leading: Icon(Icons.add),
                  title: Text('Ajouter une Note'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'grade_book',
                child: ListTile(
                  leading: Icon(Icons.book),
                  title: Text('Carnet de Notes'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: ListTile(
                  leading: Icon(Icons.upload_file),
                  title: Text('Importer les Notes'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Exporter les Notes'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.data_usage),
                  title: Text('Créer des Données d\'Exemple'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          onTap: (_) => _onTabChanged(),
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Toutes les Notes'),
            Tab(icon: Icon(Icons.publish), text: 'Publiées'),
            Tab(icon: Icon(Icons.drafts), text: 'Brouillons'),
            Tab(icon: Icon(Icons.analytics), text: 'Analyses'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Stats overview
          if (_statistics != null)
            GradesStatsCard(stats: _statistics!.toMap()),

          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher des notes par étudiant, cours ou devoir...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _applyFilters();
              },
            ),
          ),

          // Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGradesList(),
                _buildGradesList(),
                _buildGradesList(),
                _buildAnalyticsView(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showGradeEntryDialog(),
        child: const Icon(Icons.add),
        tooltip: 'Ajouter une Note',
      ),
    );
  }

  Widget _buildGradesList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return GradeListView(
      grades: _filteredGrades,
      onGradeTap: (grade) {
        // TODO: Show grade details
      },
      onEdit: _editGrade,
      onDelete: _deleteGrade,
      onPublish: (grades) => _publishGrades(grades),
    );
  }

  Widget _buildAnalyticsView() {
    if (_isLoading || _statistics == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return GradeAnalyticsView(
      statistics: _statistics!,
      grades: _grades,
    );
  }
}

extension GradeStatisticsMap on GradeStatistics {
  Map<String, dynamic> toMap() {
    return {
      'totalGrades': totalGrades,
      'publishedGrades': publishedGrades,
      'draftGrades': draftGrades,
      'pendingGrades': pendingGrades,
      'averageGrade': averageGrade,
      'medianGrade': medianGrade,
      'standardDeviation': standardDeviation,
      'gradeDistribution': gradeDistribution,
      'typeDistribution': typeDistribution.map((key, value) => MapEntry(key, {'type': key, 'count': value})).values.toList(),
      'categoryAverages': categoryAverages,
      'topPerformers': topPerformers,
      'needsAttention': needsAttention,
      'passingRate': passingRate,
      'improvementRate': improvementRate,
    };
  }
}