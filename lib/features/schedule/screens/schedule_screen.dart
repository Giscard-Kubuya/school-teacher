import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';
import '../../../core/services/schedule_service.dart';
import '../widgets/schedule_list_view.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_create_dialog.dart';
import '../widgets/schedule_filters_dialog.dart';
import '../widgets/schedule_stats_card.dart';
import '../widgets/week_schedule_view.dart';
import '../widgets/day_schedule_view.dart';

class ScheduleScreen extends StatefulWidget {
  final String teacherId;

  const ScheduleScreen({
    Key? key,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> with TickerProviderStateMixin {
  final ScheduleService _scheduleService = ScheduleService.instance;
  late TabController _tabController;

  List<Schedule> _schedules = [];
  List<Schedule> _filteredSchedules = [];
  Map<String, dynamic> _stats = {};

  // Calendar state
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();

  // Filter states
  ScheduleType? _selectedType;
  ScheduleStatus? _selectedStatus;
  SchedulePriority? _selectedPriority;
  String _searchQuery = '';

  bool _isLoading = true;
  int _currentViewIndex = 0; // 0: Day, 1: Week, 2: Month, 3: List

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
      final schedules = await _scheduleService.getSchedulesByTeacher(widget.teacherId);
      final stats = await _scheduleService.getScheduleStats(widget.teacherId);

      if (mounted) {
        setState(() {
          _schedules = schedules;
          _filteredSchedules = schedules;
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des plannings: $e')),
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
            Text('Création des données d\'exemple...'),
          ],
        ),
      ),
    );

    try {
      final success = await _scheduleService.createSampleScheduleData(widget.teacherId);

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Données d\'exemple créées avec succès!')),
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
      List<Schedule> filtered = List.from(_schedules);

      if (_selectedType != null) {
        filtered = filtered.where((s) => s.type == _selectedType).toList();
      }

      if (_selectedStatus != null) {
        filtered = filtered.where((s) => s.status == _selectedStatus).toList();
      }

      if (_selectedPriority != null) {
        filtered = filtered.where((s) => s.priority == _selectedPriority).toList();
      }

      if (_searchQuery.isNotEmpty) {
        filtered = filtered.where((s) =>
          s.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (s.description?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          (s.location?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          (s.courseName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)
        ).toList();
      }

      if (mounted) {
        setState(() {
          _filteredSchedules = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du filtrage des plannings: $e')),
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
      _filteredSchedules = _schedules;
    });
  }

  void _showFiltersDialog() {
    showDialog(
      context: context,
      builder: (context) => ScheduleFiltersDialog(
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

  void _showCreateScheduleDialog() {
    showDialog(
      context: context,
      builder: (context) => ScheduleCreateDialog(
        teacherId: widget.teacherId,
        initialDate: _selectedDay,
        onScheduleCreated: (schedule) async {
          try {
            await _scheduleService.createScheduleWithSync(schedule);
            if (mounted) {
              _loadData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Planning "${schedule.title}" créé avec succès')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la création du planning: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showScheduleDetails(Schedule schedule) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 500,
          height: 600,
          padding: const EdgeInsets.all(24),
          child: ScheduleCard(
            schedule: schedule,
            isDetailed: true,
            onEdit: () {
              Navigator.of(context).pop();
              _showEditScheduleDialog(schedule);
            },
            onDelete: () {
              Navigator.of(context).pop();
              _deleteSchedule(schedule);
            },
          ),
        ),
      ),
    );
  }

  void _showEditScheduleDialog(Schedule schedule) {
    showDialog(
      context: context,
      builder: (context) => ScheduleCreateDialog(
        teacherId: widget.teacherId,
        schedule: schedule,
        onScheduleCreated: (updatedSchedule) async {
          try {
            await _scheduleService.updateScheduleWithSync(updatedSchedule);
            if (mounted) {
              _loadData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Planning "${updatedSchedule.title}" mis à jour avec succès')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la mise à jour du planning: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _deleteSchedule(Schedule schedule) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le Planning'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${schedule.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                await _scheduleService.deleteScheduleWithSync(schedule.id);
                if (mounted) {
                  _loadData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Planning "${schedule.title}" supprimé avec succès')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la suppression du planning: $e'),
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

  List<Schedule> _getSchedulesForDay(DateTime day) {
    return _filteredSchedules.where((schedule) {
      final scheduleDate = DateTime(schedule.startTime.year, schedule.startTime.month, schedule.startTime.day);
      final targetDate = DateTime(day.year, day.month, day.day);
      return scheduleDate == targetDate;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion du Planning'),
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
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.add_circle, color: Colors.green),
                  title: Text('Créer des Données d\'Exemple'),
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
                  title: Text('Exporter le Planning'),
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
            Tab(icon: Icon(Icons.today), text: 'Jour'),
            Tab(icon: Icon(Icons.view_week), text: 'Semaine'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Mois'),
            Tab(icon: Icon(Icons.list), text: 'Liste'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Stats overview
          ScheduleStatsCard(stats: _stats),

          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher des plannings...',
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
                _buildDayView(),
                _buildWeekView(),
                _buildMonthView(),
                _buildListView(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateScheduleDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau Planning'),
      ),
    );
  }

  Widget _buildDayView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return DayScheduleView(
      selectedDay: _selectedDay,
      schedules: _getSchedulesForDay(_selectedDay),
      onScheduleTap: _showScheduleDetails,
      onDateChanged: (date) {
        setState(() => _selectedDay = date);
      },
    );
  }

  Widget _buildWeekView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return WeekScheduleView(
      selectedWeek: _selectedDay,
      schedules: _filteredSchedules,
      onScheduleTap: _showScheduleDetails,
      onWeekChanged: (date) {
        setState(() => _selectedDay = date);
      },
    );
  }

  Widget _buildMonthView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        _buildSimpleCalendar(),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _getSchedulesForDay(_selectedDay).length,
            itemBuilder: (context, index) {
              final schedule = _getSchedulesForDay(_selectedDay)[index];
              return ScheduleCard(
                schedule: schedule,
                onTap: () => _showScheduleDetails(schedule),
                onEdit: () => _showEditScheduleDialog(schedule),
                onDelete: () => _deleteSchedule(schedule),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ScheduleListView(
      schedules: _filteredSchedules,
      onScheduleTap: _showScheduleDetails,
      onEdit: _showEditScheduleDialog,
      onDelete: _deleteSchedule,
    );
  }

  Widget _buildSimpleCalendar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime(_selectedDay.year, _selectedDay.month - 1, 1);
                  });
                },
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${_getMonthName(_selectedDay.month)} ${_selectedDay.year}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime(_selectedDay.year, _selectedDay.month + 1, 1);
                  });
                },
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: _getDaysInMonth(_selectedDay),
            itemBuilder: (context, index) {
              final day = index + 1;
              final date = DateTime(_selectedDay.year, _selectedDay.month, day);
              final isSelected = _isSameDay(date, _selectedDay);
              final hasEvents = _getSchedulesForDay(date).isNotEmpty;

              return GestureDetector(
                onTap: () => setState(() => _selectedDay = date),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? Theme.of(context).colorScheme.primary : null,
                    borderRadius: BorderRadius.circular(8),
                    border: hasEvents ? Border.all(color: Theme.of(context).colorScheme.secondary) : null,
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: TextStyle(
                        color: isSelected ? Theme.of(context).colorScheme.onPrimary : null,
                        fontWeight: hasEvents ? FontWeight.bold : null,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  String _getMonthName(int month) {
    const months = [
      '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    return months[month];
  }
}