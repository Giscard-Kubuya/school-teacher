import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';

class ScheduleFiltersDialog extends StatefulWidget {
  final ScheduleType? selectedType;
  final ScheduleStatus? selectedStatus;
  final SchedulePriority? selectedPriority;
  final Function(Map<String, dynamic>) onFiltersChanged;

  const ScheduleFiltersDialog({
    Key? key,
    this.selectedType,
    this.selectedStatus,
    this.selectedPriority,
    required this.onFiltersChanged,
  }) : super(key: key);

  @override
  State<ScheduleFiltersDialog> createState() => _ScheduleFiltersDialogState();
}

class _ScheduleFiltersDialogState extends State<ScheduleFiltersDialog> {
  ScheduleType? _selectedType;
  ScheduleStatus? _selectedStatus;
  SchedulePriority? _selectedPriority;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.selectedType;
    _selectedStatus = widget.selectedStatus;
    _selectedPriority = widget.selectedPriority;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.tune, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          const Text('Filtrer les Plannings'),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Schedule Type Filter
            Text(
              'Type de Planning',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ScheduleType?>(
              value: _selectedType,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              hint: const Text('Tous les Types'),
              items: [
                const DropdownMenuItem<ScheduleType?>(
                  value: null,
                  child: Text('Tous les Types'),
                ),
                ...ScheduleType.values.map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(_getTypeDisplayName(type)),
                )),
              ],
              onChanged: (value) => setState(() => _selectedType = value),
            ),
            const SizedBox(height: 16),

            // Schedule Status Filter
            Text(
              'Statut',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ScheduleStatus?>(
              value: _selectedStatus,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              hint: const Text('Tous les Statuts'),
              items: [
                const DropdownMenuItem<ScheduleStatus?>(
                  value: null,
                  child: Text('Tous les Statuts'),
                ),
                ...ScheduleStatus.values.map((status) => DropdownMenuItem(
                  value: status,
                  child: Text(_getStatusDisplayName(status)),
                )),
              ],
              onChanged: (value) => setState(() => _selectedStatus = value),
            ),
            const SizedBox(height: 16),

            // Priority Filter
            Text(
              'Priorité',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<SchedulePriority?>(
              value: _selectedPriority,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              hint: const Text('Toutes les Priorités'),
              items: [
                const DropdownMenuItem<SchedulePriority?>(
                  value: null,
                  child: Text('Toutes les Priorités'),
                ),
                ...SchedulePriority.values.map((priority) => DropdownMenuItem(
                  value: priority,
                  child: Text(_getPriorityDisplayName(priority)),
                )),
              ],
              onChanged: (value) => setState(() => _selectedPriority = value),
            ),
            const SizedBox(height: 24),

            // Active Filters Summary
            if (_hasActiveFilters()) ...[
              Text(
                'Filtres Actifs',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _buildActiveFilterChips(),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: _clearFilters,
          child: const Text('Tout Effacer'),
        ),
        ElevatedButton(
          onPressed: _applyFilters,
          child: const Text('Appliquer les Filtres'),
        ),
      ],
    );
  }

  bool _hasActiveFilters() {
    return _selectedType != null || _selectedStatus != null || _selectedPriority != null;
  }

  List<Widget> _buildActiveFilterChips() {
    List<Widget> chips = [];

    if (_selectedType != null) {
      chips.add(Chip(
        label: Text(_getTypeDisplayName(_selectedType!)),
        deleteIcon: const Icon(Icons.close, size: 16),
        onDeleted: () => setState(() => _selectedType = null),
      ));
    }

    if (_selectedStatus != null) {
      chips.add(Chip(
        label: Text(_getStatusDisplayName(_selectedStatus!)),
        deleteIcon: const Icon(Icons.close, size: 16),
        onDeleted: () => setState(() => _selectedStatus = null),
      ));
    }

    if (_selectedPriority != null) {
      chips.add(Chip(
        label: Text(_getPriorityDisplayName(_selectedPriority!)),
        deleteIcon: const Icon(Icons.close, size: 16),
        onDeleted: () => setState(() => _selectedPriority = null),
      ));
    }

    return chips;
  }

  void _clearFilters() {
    setState(() {
      _selectedType = null;
      _selectedStatus = null;
      _selectedPriority = null;
    });
  }

  void _applyFilters() {
    widget.onFiltersChanged({
      'type': _selectedType,
      'status': _selectedStatus,
      'priority': _selectedPriority,
    });
    Navigator.of(context).pop();
  }

  String _getTypeDisplayName(ScheduleType type) {
    switch (type) {
      case ScheduleType.lecture:
        return 'Cours Magistral';
      case ScheduleType.lab:
        return 'Séance de Travaux Pratiques';
      case ScheduleType.tutorial:
        return 'Tutorat';
      case ScheduleType.exam:
        return 'Examen';
      case ScheduleType.meeting:
        return 'Réunion';
      case ScheduleType.seminar:
        return 'Séminaire';
      case ScheduleType.consultation:
        return 'Consultation';
      case ScheduleType.conference:
        return 'Conférence';
      case ScheduleType.workshop:
        return 'Atelier';
      case ScheduleType.break_time:
        return 'Pause';
      case ScheduleType.office_hours:
        return 'Heures de Bureau';
      case ScheduleType.other:
        return 'Autre';
    }
  }

  String _getStatusDisplayName(ScheduleStatus status) {
    switch (status) {
      case ScheduleStatus.scheduled:
        return 'Planifié';
      case ScheduleStatus.inProgress:
        return 'En Cours';
      case ScheduleStatus.completed:
        return 'Terminé';
      case ScheduleStatus.cancelled:
        return 'Annulé';
      case ScheduleStatus.postponed:
        return 'Reporté';
    }
  }

  String _getPriorityDisplayName(SchedulePriority priority) {
    switch (priority) {
      case SchedulePriority.low:
        return 'Faible';
      case SchedulePriority.medium:
        return 'Moyen';
      case SchedulePriority.high:
        return 'Élevé';
      case SchedulePriority.urgent:
        return 'Urgent';
    }
  }
}