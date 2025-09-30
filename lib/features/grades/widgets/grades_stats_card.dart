import 'package:flutter/material.dart';

class GradesStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const GradesStatsCard({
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
    final totalGrades = stats['totalGrades'] ?? 0;
    final publishedGrades = stats['publishedGrades'] ?? 0;
    final draftGrades = stats['draftGrades'] ?? 0;
    final pendingGrades = stats['pendingGrades'] ?? 0;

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
          _buildCompactStat(context, 'Total', totalGrades.toString(), Icons.grade, Colors.blue),
          _buildDivider(),
          _buildCompactStat(context, 'Publiées', publishedGrades.toString(), Icons.publish, Colors.green),
          _buildDivider(),
          _buildCompactStat(context, 'Brouillons', draftGrades.toString(), Icons.drafts, draftGrades > 0 ? Colors.orange : Colors.grey),
          _buildDivider(),
          _buildCompactStat(context, 'En Attente', pendingGrades.toString(), Icons.pending, pendingGrades > 0 ? Colors.amber : Colors.grey),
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

    final total = stats['totalGrades'] as int? ?? 0;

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
      case 'assignment':
        return 'Devoir';
      case 'quiz':
        return 'Quiz';
      case 'exam':
        return 'Examen';
      case 'project':
        return 'Projet';
      case 'participation':
        return 'Participation';
      case 'homework':
        return 'Devoirs à la Maison';
      case 'lab':
        return 'Laboratoire';
      case 'midterm':
        return 'Examen de Mi-Session';
      case 'final_exam':
        return 'Examen Final';
      case 'extra_credit':
        return 'Crédit Supplémentaire';
      case 'attendance':
        return 'Présence';
      case 'presentation':
        return 'Présentation';
      case 'discussion':
        return 'Discussion';
      case 'portfolio':
        return 'Portfolio';
      case 'other':
        return 'Autre';
      default:
        return type;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'assignment':
        return Colors.blue;
      case 'quiz':
        return Colors.green;
      case 'exam':
        return Colors.red;
      case 'project':
        return Colors.purple;
      case 'participation':
        return Colors.orange;
      case 'homework':
        return Colors.teal;
      case 'lab':
        return Colors.indigo;
      case 'midterm':
        return Colors.deepOrange;
      case 'final_exam':
        return Colors.brown;
      case 'extra_credit':
        return Colors.amber;
      case 'attendance':
        return Colors.cyan;
      case 'presentation':
        return Colors.pink;
      case 'discussion':
        return Colors.lime;
      case 'portfolio':
        return Colors.deepPurple;
      case 'other':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}

class QuickGradesStatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;

  const QuickGradesStatsRow({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final publishedGrades = stats['publishedGrades'] ?? 0;
    final draftGrades = stats['draftGrades'] ?? 0;
    final averageGrade = stats['averageGrade'] ?? 0.0;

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
            'Publiées',
            publishedGrades.toString(),
            Icons.publish,
            publishedGrades > 0 ? Colors.green : Colors.grey,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'Brouillons',
            draftGrades.toString(),
            Icons.drafts,
            draftGrades > 0 ? Colors.orange : Colors.grey,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'Moyenne',
            '${averageGrade.toStringAsFixed(1)}%',
            Icons.trending_up,
            _getAverageColor(averageGrade),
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

  Color _getAverageColor(double average) {
    if (average >= 90) return Colors.green;
    if (average >= 80) return Colors.lightGreen;
    if (average >= 70) return Colors.orange;
    if (average >= 60) return Colors.deepOrange;
    return Colors.red;
  }
}

class GradeMetricsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const GradeMetricsCard({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final passingRate = stats['passingRate'] ?? 0.0;
    final averageGrade = stats['averageGrade'] ?? 0.0;
    final improvementRate = stats['improvementRate'] ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Métriques des Notes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            _buildMetricItem(
              context,
              'Taux de Réussite',
              '${(passingRate * 100).toStringAsFixed(1)}%',
              'Étudiants obtenant des notes de passage',
              Icons.check_circle,
              _getPassingRateColor(passingRate),
            ),
            const SizedBox(height: 12),
            _buildProgressBar(
              context,
              passingRate,
              _getPassingRateColor(passingRate),
            ),
            const SizedBox(height: 16),
            _buildMetricItem(
              context,
              'Moyenne de la Classe',
              '${averageGrade.toStringAsFixed(1)}%',
              'Performance globale de la classe',
              Icons.trending_up,
              _getAverageColor(averageGrade),
            ),
            const SizedBox(height: 12),
            _buildProgressBar(
              context,
              averageGrade / 100,
              _getAverageColor(averageGrade),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    BuildContext context,
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 20,
            color: color,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar(BuildContext context, double progress, Color color) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(3),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }

  Color _getPassingRateColor(double rate) {
    if (rate >= 0.9) return Colors.green;
    if (rate >= 0.8) return Colors.lightGreen;
    if (rate >= 0.7) return Colors.orange;
    if (rate >= 0.6) return Colors.deepOrange;
    return Colors.red;
  }

  Color _getAverageColor(double average) {
    if (average >= 90) return Colors.green;
    if (average >= 80) return Colors.lightGreen;
    if (average >= 70) return Colors.orange;
    if (average >= 60) return Colors.deepOrange;
    return Colors.red;
  }
}