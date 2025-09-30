import 'package:flutter/material.dart';

class AssignmentStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const AssignmentStatsCard({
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
    final totalAssignments = stats['totalAssignments'] ?? 0;
    final publishedAssignments = stats['publishedAssignments'] ?? 0;
    final needingGrading = stats['needingGrading'] ?? 0;
    final overdueAssignments = stats['overdueAssignments'] ?? 0;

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
          _buildCompactStat(context, 'Total', totalAssignments.toString(), Icons.assignment, Colors.blue),
          _buildDivider(),
          _buildCompactStat(context, 'Publiés', publishedAssignments.toString(), Icons.publish, Colors.green),
          _buildDivider(),
          _buildCompactStat(context, 'Notation', needingGrading.toString(), Icons.grading, needingGrading > 0 ? Colors.orange : Colors.grey),
          _buildDivider(),
          _buildCompactStat(context, 'En Retard', overdueAssignments.toString(), Icons.warning, overdueAssignments > 0 ? Colors.red : Colors.grey),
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

    final total = stats['totalAssignments'] as int? ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            'Types : ',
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
      case 'essay':
        return 'Dissertation';
      case 'quiz':
        return 'Quiz';
      case 'exam':
        return 'Examen';
      case 'project':
        return 'Projet';
      case 'homework':
        return 'Devoir à la Maison';
      case 'lab':
        return 'Labo';
      case 'presentation':
        return 'Présentation';
      case 'discussion':
        return 'Discussion';
      case 'group_work':
        return 'Travail de Groupe';
      case 'research':
        return 'Recherche';
      case 'coding':
        return 'Programmation';
      case 'other':
        return 'Autre';
      default:
        return type;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'quiz':
        return Colors.blue;
      case 'exam':
        return Colors.red;
      case 'project':
        return Colors.purple;
      case 'homework':
        return Colors.green;
      case 'essay':
        return Colors.orange;
      case 'lab':
        return Colors.teal;
      case 'presentation':
        return Colors.indigo;
      case 'discussion':
        return Colors.brown;
      case 'group_work':
        return Colors.cyan;
      case 'research':
        return Colors.pink;
      case 'coding':
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }
}

class QuickStatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;

  const QuickStatsRow({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final needingGrading = stats['needingGrading'] ?? 0;
    final overdueAssignments = stats['overdueAssignments'] ?? 0;
    final publishedAssignments = stats['publishedAssignments'] ?? 0;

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
            'Publiés',
            publishedAssignments.toString(),
            Icons.publish,
            Colors.green,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'À Noter',
            needingGrading.toString(),
            Icons.grading,
            needingGrading > 0 ? Colors.orange : Colors.grey,
          ),
          _buildDivider(),
          _buildQuickStat(
            context,
            'En Retard',
            overdueAssignments.toString(),
            Icons.warning,
            overdueAssignments > 0 ? Colors.red : Colors.grey,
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

class AssignmentMetricsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const AssignmentMetricsCard({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final submissionRate = stats['submissionRate'] ?? {};
    final totalAssignments = submissionRate['total_assignments'] ?? 0;
    final assignmentsWithSubmissions = submissionRate['assignments_with_submissions'] ?? 0;
    final submissionPercentage = totalAssignments > 0
        ? ((assignmentsWithSubmissions / totalAssignments) * 100).round()
        : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Métriques de Soumission',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            _buildMetricItem(
              context,
              'Taux de Soumission',
              '$submissionPercentage%',
              '$assignmentsWithSubmissions of $totalAssignments assignments have submissions',
              Icons.upload_file,
              _getSubmissionRateColor(submissionPercentage),
            ),
            const SizedBox(height: 12),
            _buildProgressBar(
              context,
              submissionPercentage / 100,
              _getSubmissionRateColor(submissionPercentage),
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

  Color _getSubmissionRateColor(int percentage) {
    if (percentage >= 80) return Colors.green;
    if (percentage >= 60) return Colors.orange;
    if (percentage >= 40) return Colors.red;
    return Colors.grey;
  }
}