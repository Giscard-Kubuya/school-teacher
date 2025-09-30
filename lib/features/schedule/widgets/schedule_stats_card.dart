import 'package:flutter/material.dart';

class ScheduleStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const ScheduleStatsCard({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCompactStatsRow(context),
          if (stats['typeDistribution'] != null) ...[
            const SizedBox(height: 12),
            _buildCompactTypeDistribution(context),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactStatsRow(BuildContext context) {
    final totalSchedules = stats['totalSchedules'] ?? 0;
    final weekSchedules = stats['weekSchedules'] ?? 0;
    final monthSchedules = stats['monthSchedules'] ?? 0;
    final upcomingSchedules = stats['upcomingSchedules'] ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildCompactStat(context, 'Total', totalSchedules.toString(), Icons.calendar_today, Colors.blue),
          _buildDivider(),
          _buildCompactStat(context, 'Cette Semaine', weekSchedules.toString(), Icons.view_week, Colors.green),
          _buildDivider(),
          _buildCompactStat(context, 'Ce Mois', monthSchedules.toString(), Icons.calendar_month, Colors.orange),
          _buildDivider(),
          _buildCompactStat(context, 'À Venir', upcomingSchedules.toString(), Icons.schedule, upcomingSchedules > 0 ? Colors.purple : Colors.grey),
        ],
      ),
    );
  }

  Widget _buildCompactStat(BuildContext context, String label, String value, IconData icon, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 40,
      width: 1,
      color: Colors.grey.withValues(alpha: 0.3),
    );
  }

  Widget _buildCompactTypeDistribution(BuildContext context) {
    final typeDistribution = stats['typeDistribution'] as List<Map<String, dynamic>>?;

    if (typeDistribution == null || typeDistribution.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = stats['totalSchedules'] as int? ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            'Types: ',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < typeDistribution.take(4).length; i++) ...[
                    _buildCompactTypeItem(context, typeDistribution[i], total),
                    if (i < typeDistribution.take(4).length - 1) ...[
                      const SizedBox(width: 8),
                      Text(
                        '|',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTypeItem(BuildContext context, Map<String, dynamic> item, int total) {
    final type = item['type'] as String;
    final count = item['count'] as int;
    final percentage = total > 0 ? (count / total * 100).round() : 0;
    final typeName = _getTypeDisplayName(type);
    final color = _getTypeColor(type);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$typeName $count($percentage%)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _getTypeDisplayName(String type) {
    switch (type) {
      case 'lecture':
        return 'Cours Magistral';
      case 'lab':
        return 'TP';
      case 'tutorial':
        return 'Tutorat';
      case 'exam':
        return 'Examen';
      case 'meeting':
        return 'Réunion';
      case 'seminar':
        return 'Séminaire';
      case 'consultation':
        return 'Consultation';
      case 'conference':
        return 'Conférence';
      case 'workshop':
        return 'Atelier';
      case 'break_time':
        return 'Pause';
      case 'office_hours':
        return 'Heures de Bureau';
      case 'other':
        return 'Autre';
      default:
        return type;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'lecture':
        return Colors.blue;
      case 'lab':
        return Colors.green;
      case 'tutorial':
        return Colors.orange;
      case 'exam':
        return Colors.red;
      case 'meeting':
        return Colors.purple;
      case 'seminar':
        return Colors.indigo;
      case 'consultation':
        return Colors.teal;
      case 'conference':
        return Colors.deepPurple;
      case 'workshop':
        return Colors.brown;
      case 'break_time':
        return Colors.grey;
      case 'office_hours':
        return Colors.amber;
      case 'other':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }
}

class QuickScheduleStatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;

  const QuickScheduleStatsRow({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final todaySchedules = stats['todaySchedules'] ?? 0;
    final tomorrowSchedules = stats['tomorrowSchedules'] ?? 0;
    final weekSchedules = stats['weekSchedules'] ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildQuickStat(
            context,
            'Aujourd\'hui',
            todaySchedules.toString(),
            Icons.today,
            todaySchedules > 0 ? Colors.green : Colors.grey,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'Demain',
            tomorrowSchedules.toString(),
            Icons.event,
            tomorrowSchedules > 0 ? Colors.blue : Colors.grey,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'Cette Semaine',
            weekSchedules.toString(),
            Icons.view_week,
            weekSchedules > 0 ? Colors.orange : Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 20,
          color: color,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 40,
      width: 1,
      color: Colors.grey.withValues(alpha: 0.3),
    );
  }
}