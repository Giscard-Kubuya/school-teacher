import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';
import 'schedule_card.dart';

class ScheduleListView extends StatelessWidget {
  final List<Schedule> schedules;
  final Function(Schedule)? onScheduleTap;
  final Function(Schedule)? onEdit;
  final Function(Schedule)? onDelete;
  final bool isCompact;

  const ScheduleListView({
    Key? key,
    required this.schedules,
    this.onScheduleTap,
    this.onEdit,
    this.onDelete,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return _buildEmptyState(context);
    }

    // Group schedules by date
    final groupedSchedules = _groupSchedulesByDate();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedSchedules.length,
      itemBuilder: (context, index) {
        final entry = groupedSchedules.entries.elementAt(index);
        final date = entry.key;
        final daySchedules = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDateHeader(context, date),
            ...daySchedules.map((schedule) => ScheduleCard(
              schedule: schedule,
              isCompact: isCompact,
              onTap: () => onScheduleTap?.call(schedule),
              onEdit: () => onEdit?.call(schedule),
              onDelete: () => onDelete?.call(schedule),
            )),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun planning trouvé',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Créez votre premier planning pour commencer',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateHeader(BuildContext context, DateTime date) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduleDate = DateTime(date.year, date.month, date.day);

    String dateText;
    Color? backgroundColor;
    Color? textColor;

    if (scheduleDate == today) {
      dateText = 'Aujourd\'hui, ${_formatDate(date)}';
      backgroundColor = theme.colorScheme.primary;
      textColor = theme.colorScheme.onPrimary;
    } else if (scheduleDate == today.add(const Duration(days: 1))) {
      dateText = 'Demain, ${_formatDate(date)}';
      backgroundColor = theme.colorScheme.secondary;
      textColor = theme.colorScheme.onSecondary;
    } else if (scheduleDate == today.subtract(const Duration(days: 1))) {
      dateText = 'Hier, ${_formatDate(date)}';
      backgroundColor = theme.colorScheme.surfaceContainerHighest;
      textColor = theme.colorScheme.onSurfaceVariant;
    } else {
      dateText = _formatDate(date);
      backgroundColor = theme.colorScheme.surfaceContainerHighest;
      textColor = theme.colorScheme.onSurface;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        dateText,
        style: theme.textTheme.titleSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Map<DateTime, List<Schedule>> _groupSchedulesByDate() {
    final Map<DateTime, List<Schedule>> grouped = {};

    for (final schedule in schedules) {
      final date = DateTime(
        schedule.startTime.year,
        schedule.startTime.month,
        schedule.startTime.day,
      );

      if (!grouped.containsKey(date)) {
        grouped[date] = [];
      }
      grouped[date]!.add(schedule);
    }

    // Sort schedules within each day
    for (final scheduleList in grouped.values) {
      scheduleList.sort((a, b) => a.startTime.compareTo(b.startTime));
    }

    // Sort dates
    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Map.fromEntries(sortedEntries);
  }

  String _formatDate(DateTime date) {
    const months = [
      '', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];

    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month]} ${date.year}';
  }
}