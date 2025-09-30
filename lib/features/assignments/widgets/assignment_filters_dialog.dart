import 'package:flutter/material.dart';
import '../../../core/models/assignment.dart';

class AssignmentFiltersDialog extends StatefulWidget {
  final AssignmentType? selectedType;
  final AssignmentStatus? selectedStatus;
  final AssignmentPriority? selectedPriority;
  final Function(Map<String, dynamic>) onFiltersChanged;

  const AssignmentFiltersDialog({
    super.key,
    this.selectedType,
    this.selectedStatus,
    this.selectedPriority,
    required this.onFiltersChanged,
  });

  @override
  State<AssignmentFiltersDialog> createState() => _AssignmentFiltersDialogState();
}

class _AssignmentFiltersDialogState extends State<AssignmentFiltersDialog> {
  AssignmentType? _selectedType;
  AssignmentStatus? _selectedStatus;
  AssignmentPriority? _selectedPriority;
  DateTime? _dueDateStart;
  DateTime? _dueDateEnd;
  double? _minPoints;
  double? _maxPoints;
  bool _overdueOnly = false;
  bool _publishedOnly = false;
  bool _withSubmissionsOnly = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.selectedType;
    _selectedStatus = widget.selectedStatus;
    _selectedPriority = widget.selectedPriority;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 500,
        height: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTypeFilter(),
                    const SizedBox(height: 20),
                    _buildStatusFilter(),
                    const SizedBox(height: 20),
                    _buildPriorityFilter(),
                    const SizedBox(height: 20),
                    _buildDateRangeFilter(),
                    const SizedBox(height: 20),
                    _buildPointsFilter(),
                    const SizedBox(height: 20),
                    _buildQuickFilters(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(
          Icons.filter_list,
          size: 24,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Text(
          'Filtrer les Devoirs',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const Spacer(),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }

  Widget _buildTypeFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de Devoir',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<AssignmentType?>(
          value: _selectedType,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Tous les types',
          ),
          items: [
            const DropdownMenuItem<AssignmentType?>(
              value: null,
              child: Text('Tous les types'),
            ),
            ...AssignmentType.values.map((type) {
              return DropdownMenuItem<AssignmentType?>(
                value: type,
                child: Text(_getTypeDisplayName(type)),
              );
            }),
          ],
          onChanged: (value) {
            setState(() => _selectedType = value);
          },
        ),
      ],
    );
  }

  Widget _buildStatusFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statut',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<AssignmentStatus?>(
          value: _selectedStatus,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Tous les statuts',
          ),
          items: [
            const DropdownMenuItem<AssignmentStatus?>(
              value: null,
              child: Text('Tous les statuts'),
            ),
            ...AssignmentStatus.values.map((status) {
              return DropdownMenuItem<AssignmentStatus?>(
                value: status,
                child: Text(_getStatusDisplayName(status)),
              );
            }),
          ],
          onChanged: (value) {
            setState(() => _selectedStatus = value);
          },
        ),
      ],
    );
  }

  Widget _buildPriorityFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Priorité',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<AssignmentPriority?>(
          value: _selectedPriority,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Toutes les priorités',
          ),
          items: [
            const DropdownMenuItem<AssignmentPriority?>(
              value: null,
              child: Text('Toutes les priorités'),
            ),
            ...AssignmentPriority.values.map((priority) {
              return DropdownMenuItem<AssignmentPriority?>(
                value: priority,
                child: Text(_getPriorityDisplayName(priority)),
              );
            }),
          ],
          onChanged: (value) {
            setState(() => _selectedPriority = value);
          },
        ),
      ],
    );
  }

  Widget _buildDateRangeFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plage de Dates d\'Échéance',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ListTile(
                title: const Text('De'),
                subtitle: Text(_dueDateStart != null
                    ? _formatDate(_dueDateStart!)
                    : 'Non définie'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, true),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ListTile(
                title: const Text('À'),
                subtitle: Text(_dueDateEnd != null
                    ? _formatDate(_dueDateEnd!)
                    : 'Non définie'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, false),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        if (_dueDateStart != null || _dueDateEnd != null)
          TextButton(
            onPressed: _clearDateRange,
            child: const Text('Effacer la plage de dates'),
          ),
      ],
    );
  }

  Widget _buildPointsFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plage de Points',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Points Minimum',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _minPoints = double.tryParse(value);
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Points Maximum',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _maxPoints = double.tryParse(value);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filtres Rapides',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          title: const Text('Devoirs en retard seulement'),
          value: _overdueOnly,
          onChanged: (value) {
            setState(() => _overdueOnly = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          title: const Text('Devoirs publiés seulement'),
          value: _publishedOnly,
          onChanged: (value) {
            setState(() => _publishedOnly = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          title: const Text('Devoirs avec soumissions seulement'),
          value: _withSubmissionsOnly,
          onChanged: (value) {
            setState(() => _withSubmissionsOnly = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: _clearAllFilters,
          child: const Text('Tout Effacer'),
        ),
        Row(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _applyFilters,
              child: const Text('Appliquer les Filtres'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        if (isStartDate) {
          _dueDateStart = date;
        } else {
          _dueDateEnd = date;
        }
      });
    }
  }

  void _clearDateRange() {
    setState(() {
      _dueDateStart = null;
      _dueDateEnd = null;
    });
  }

  void _clearAllFilters() {
    setState(() {
      _selectedType = null;
      _selectedStatus = null;
      _selectedPriority = null;
      _dueDateStart = null;
      _dueDateEnd = null;
      _minPoints = null;
      _maxPoints = null;
      _overdueOnly = false;
      _publishedOnly = false;
      _withSubmissionsOnly = false;
    });
  }

  void _applyFilters() {
    final filters = <String, dynamic>{
      'type': _selectedType,
      'status': _selectedStatus,
      'priority': _selectedPriority,
      'dueDateStart': _dueDateStart,
      'dueDateEnd': _dueDateEnd,
      'minPoints': _minPoints,
      'maxPoints': _maxPoints,
      'overdueOnly': _overdueOnly,
      'publishedOnly': _publishedOnly,
      'withSubmissionsOnly': _withSubmissionsOnly,
    };

    widget.onFiltersChanged(filters);
    Navigator.of(context).pop();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getTypeDisplayName(AssignmentType type) {
    switch (type) {
      case AssignmentType.essay:
        return 'Dissertation';
      case AssignmentType.quiz:
        return 'Quiz';
      case AssignmentType.exam:
        return 'Examen';
      case AssignmentType.project:
        return 'Projet';
      case AssignmentType.homework:
        return 'Devoir à la Maison';
      case AssignmentType.lab:
        return 'Travail de Laboratoire';
      case AssignmentType.presentation:
        return 'Présentation';
      case AssignmentType.discussion:
        return 'Discussion';
      case AssignmentType.group_work:
        return 'Travail de Groupe';
      case AssignmentType.research:
        return 'Recherche';
      case AssignmentType.coding:
        return 'Devoir de Programmation';
      case AssignmentType.other:
        return 'Autre';
    }
  }

  String _getStatusDisplayName(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.draft:
        return 'Brouillon';
      case AssignmentStatus.published:
        return 'Publié';
      case AssignmentStatus.active:
        return 'Actif';
      case AssignmentStatus.completed:
        return 'Terminé';
      case AssignmentStatus.grading:
        return 'Notation';
      case AssignmentStatus.graded:
        return 'Noté';
      case AssignmentStatus.archived:
        return 'Archivé';
    }
  }

  String _getPriorityDisplayName(AssignmentPriority priority) {
    switch (priority) {
      case AssignmentPriority.low:
        return 'Faible';
      case AssignmentPriority.medium:
        return 'Moyen';
      case AssignmentPriority.high:
        return 'Élevé';
      case AssignmentPriority.urgent:
        return 'Urgent';
    }
  }
}