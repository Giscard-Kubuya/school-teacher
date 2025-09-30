import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';
import 'schedule_card.dart';

class DayScheduleView extends StatelessWidget {
  final DateTime selectedDay;
  final List<Schedule> schedules;
  final Function(Schedule)? onScheduleTap;
  final Function(DateTime)? onDateChanged;

  const DayScheduleView({
    Key? key,
    required this.selectedDay,
    required this.schedules,
    this.onScheduleTap,
    this.onDateChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sortedSchedules = List<Schedule>.from(schedules)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Column(
      children: [
        _buildDateHeader(context),
        _buildTimeNavigation(context),
        Expanded(
          child: sortedSchedules.isEmpty
              ? _buildEmptyState(context)
              : _buildScheduleTimeline(context, sortedSchedules),
        ),
      ],
    );
  }

  Widget _buildDateHeader(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isToday = DateTime(selectedDay.year, selectedDay.month, selectedDay.day) ==
        DateTime(now.year, now.month, now.day);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => onDateChanged?.call(selectedDay.subtract(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  isToday ? 'Aujourd\'hui' : _formatDate(selectedDay),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isToday ? theme.colorScheme.primary : null,
                  ),
                ),
                Text(
                  _formatFullDate(selectedDay),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => onDateChanged?.call(selectedDay.add(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeNavigation(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildTimeButton(context, 'Matin', Icons.wb_sunny, () {
            _scrollToTime(context, 8);
          }),
          const SizedBox(width: 8),
          _buildTimeButton(context, 'Après-midi', Icons.wb_sunny_outlined, () {
            _scrollToTime(context, 12);
          }),
          const SizedBox(width: 8),
          _buildTimeButton(context, 'Soir', Icons.brightness_3, () {
            _scrollToTime(context, 17);
          }),
          const Spacer(),
          Text(
            '${schedules.length} événements',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeButton(BuildContext context, String label, IconData icon, VoidCallback onPressed) {
    final theme = Theme.of(context);

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: theme.textTheme.bodySmall,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.today,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun événement planifié',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez votre premier événement pour ${_formatDate(selectedDay)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTimeline(BuildContext context, List<Schedule> sortedSchedules) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 24, // 24 hours
      itemBuilder: (context, hourIndex) {
        final hour = hourIndex;
        final hourSchedules = sortedSchedules.where((s) => s.startTime.hour == hour).toList();

        return _buildHourSlot(context, hour, hourSchedules);
      },
    );
  }

  Widget _buildHourSlot(BuildContext context, int hour, List<Schedule> hourSchedules) {
    final theme = Theme.of(context);
    final hourString = hour.toString().padLeft(2, '0');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time label
          SizedBox(
            width: 60,
            child: Text(
              '$hourString:00',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Schedule cards
          Expanded(
            child: Column(
              children: hourSchedules.isEmpty
                  ? [
                      Container(
                        height: 40,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: theme.dividerColor,
                              width: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ]
                  : hourSchedules.map((schedule) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ScheduleCard(
                          schedule: schedule,
                          isCompact: true,
                          onTap: () => onScheduleTap?.call(schedule),
                        ),
                      );
                    }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _scrollToTime(BuildContext context, int hour) {
    // TODO: Implement scroll to specific time
    // This would require a ScrollController to be passed down
  }

  String _formatDate(DateTime date) {
    const days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
    return days[date.weekday - 1];
  }

  String _formatFullDate(DateTime date) {
    const months = [
      '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    return '${date.day} ${months[date.month]} ${date.year}';
  }
}