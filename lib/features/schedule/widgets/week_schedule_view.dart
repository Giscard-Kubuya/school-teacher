import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';
import 'schedule_card.dart';

class WeekScheduleView extends StatelessWidget {
  final DateTime selectedWeek;
  final List<Schedule> schedules;
  final Function(Schedule)? onScheduleTap;
  final Function(DateTime)? onWeekChanged;

  const WeekScheduleView({
    Key? key,
    required this.selectedWeek,
    required this.schedules,
    this.onScheduleTap,
    this.onWeekChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final weekStart = _getWeekStart(selectedWeek);
    final weekDays = List.generate(7, (index) => weekStart.add(Duration(days: index)));

    return Column(
      children: [
        _buildWeekHeader(context, weekStart),
        _buildDayHeaders(context, weekDays),
        Expanded(
          child: _buildWeekGrid(context, weekDays),
        ),
      ],
    );
  }

  Widget _buildWeekHeader(BuildContext context, DateTime weekStart) {
    final theme = Theme.of(context);
    final weekEnd = weekStart.add(const Duration(days: 6));

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => onWeekChanged?.call(selectedWeek.subtract(const Duration(days: 7))),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${_formatShortDate(weekStart)} - ${_formatShortDate(weekEnd)}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_formatMonth(weekStart)} ${weekStart.year}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => onWeekChanged?.call(selectedWeek.add(const Duration(days: 7))),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildDayHeaders(BuildContext context, List<DateTime> weekDays) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: weekDays.map((day) {
          final isToday = DateTime(day.year, day.month, day.day) == today;
          final daySchedules = _getSchedulesForDay(day);

          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isToday ? theme.colorScheme.primary.withOpacity(0.1) : null,
                borderRadius: BorderRadius.circular(8),
                border: isToday ? Border.all(color: theme.colorScheme.primary) : null,
              ),
              child: Column(
                children: [
                  Text(
                    _getDayName(day),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isToday ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isToday ? theme.colorScheme.primary : null,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  if (daySchedules.isNotEmpty)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWeekGrid(BuildContext context, List<DateTime> weekDays) {
    return Row(
      children: weekDays.map((day) {
        final daySchedules = _getSchedulesForDay(day);

        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            child: _buildDayColumn(context, day, daySchedules),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDayColumn(BuildContext context, DateTime day, List<Schedule> daySchedules) {
    if (daySchedules.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(8),
        child: Text(
          'Aucun événement',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(4),
      itemCount: daySchedules.length,
      itemBuilder: (context, index) {
        final schedule = daySchedules[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 4),
          child: _buildCompactScheduleCard(context, schedule),
        );
      },
    );
  }

  Widget _buildCompactScheduleCard(BuildContext context, Schedule schedule) {
    final theme = Theme.of(context);
    final color = _getScheduleColor(schedule);

    return GestureDetector(
      onTap: () => onScheduleTap?.call(schedule),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              schedule.timeDisplay.split(' - ')[0], // Start time only
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              schedule.title,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (schedule.location != null)
              Text(
                schedule.location!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  List<Schedule> _getSchedulesForDay(DateTime day) {
    return schedules.where((schedule) {
      final scheduleDate = DateTime(schedule.startTime.year, schedule.startTime.month, schedule.startTime.day);
      final targetDate = DateTime(day.year, day.month, day.day);
      return scheduleDate == targetDate;
    }).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  DateTime _getWeekStart(DateTime date) {
    final weekday = date.weekday;
    return date.subtract(Duration(days: weekday - 1));
  }

  String _getDayName(DateTime date) {
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return days[date.weekday - 1];
  }

  String _formatShortDate(DateTime date) {
    return '${date.day}/${date.month}';
  }

  String _formatMonth(DateTime date) {
    const months = [
      '', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    return months[date.month];
  }

  Color _getScheduleColor(Schedule schedule) {
    if (schedule.color != null) {
      return Color(int.parse(schedule.color!.replaceFirst('#', '0xFF')));
    }

    switch (schedule.type) {
      case ScheduleType.lecture:
        return Colors.blue;
      case ScheduleType.lab:
        return Colors.green;
      case ScheduleType.tutorial:
        return Colors.orange;
      case ScheduleType.exam:
        return Colors.red;
      case ScheduleType.meeting:
        return Colors.purple;
      case ScheduleType.seminar:
        return Colors.indigo;
      case ScheduleType.consultation:
        return Colors.teal;
      case ScheduleType.conference:
        return Colors.deepPurple;
      case ScheduleType.workshop:
        return Colors.brown;
      case ScheduleType.break_time:
        return Colors.grey;
      case ScheduleType.office_hours:
        return Colors.amber;
      case ScheduleType.other:
        return Colors.blueGrey;
    }
  }
}