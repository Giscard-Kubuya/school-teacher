import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';

class GradeAnalyticsView extends StatelessWidget {
  final GradeStatistics statistics;
  final List<Grade> grades;

  const GradeAnalyticsView({
    super.key,
    required this.statistics,
    required this.grades,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOverviewSection(context),
          const SizedBox(height: 24),
          _buildGradeDistribution(context),
          const SizedBox(height: 24),
          _buildTypeAnalysis(context),
          const SizedBox(height: 24),
          _buildPerformanceMetrics(context),
          const SizedBox(height: 24),
          _buildTrendsSection(context),
        ],
      ),
    );
  }

  Widget _buildOverviewSection(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aperçu des Analyses de Notes',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2,
          children: [
            _buildMetricCard(
              context,
              'Moyenne de la Classe',
              '${statistics.averageGrade.toStringAsFixed(1)}%',
              Icons.trending_up,
              _getAverageColor(statistics.averageGrade),
            ),
            _buildMetricCard(
              context,
              'Taux de Réussite',
              '${(statistics.passingRate * 100).toStringAsFixed(1)}%',
              Icons.check_circle,
              _getPassingRateColor(statistics.passingRate),
            ),
            _buildMetricCard(
              context,
              'Note Médiane',
              '${statistics.medianGrade.toStringAsFixed(1)}%',
              Icons.analytics,
              theme.colorScheme.primary,
            ),
            _buildMetricCard(
              context,
              'Écart-Type',
              statistics.standardDeviation.toStringAsFixed(1),
              Icons.scatter_plot,
              theme.colorScheme.secondary,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradeDistribution(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Distribution des Notes',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ...statistics.gradeDistribution.entries.map((entry) {
                  final percentage = statistics.totalGrades > 0
                      ? (entry.value / statistics.totalGrades) * 100
                      : 0.0;
                  return _buildDistributionBar(
                    context,
                    entry.key,
                    entry.value,
                    percentage,
                    _getGradeColor(entry.key),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDistributionBar(
    BuildContext context,
    String grade,
    int count,
    double percentage,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                grade,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '$count (${percentage.toStringAsFixed(1)}%)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: color.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeAnalysis(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analyse par Type de Devoir',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            ...statistics.typeDistribution.entries.map((entry) {
              final averageForType = _calculateTypeAverage(entry.key);
              return _buildTypeCard(
                context,
                entry.key,
                entry.value,
                averageForType,
                _getTypeColor(entry.key),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeCard(
    BuildContext context,
    String type,
    int count,
    double average,
    Color color,
  ) {
    final theme = Theme.of(context);
    final typeName = _getTypeDisplayName(type);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    typeName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$count devoirs',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Moy: ${average.toStringAsFixed(1)}%',
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceMetrics(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aperçus de Performance',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildPerformanceCard(
                context,
                'Meilleurs Élèves',
                statistics.topPerformers.length,
                'Étudiants excellents',
                Icons.star,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildPerformanceCard(
                context,
                'Nécessite de l\'Attention',
                statistics.needsAttention.length,
                'Étudiants en difficulté',
                Icons.warning,
                Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPerformanceCard(
    BuildContext context,
    String title,
    int count,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              count.toString(),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendsSection(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tendances d\'Amélioration',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.trending_up,
                      color: statistics.improvementRate >= 0 ? Colors.green : Colors.red,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Taux d\'Amélioration Global',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${statistics.improvementRate >= 0 ? '+' : ''}${statistics.improvementRate.toStringAsFixed(1)}%',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: statistics.improvementRate >= 0 ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  statistics.improvementRate >= 0
                      ? 'Les performances de la classe s\'améliorent'
                      : 'Les performances de la classe nécessitent de l\'attention',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  double _calculateTypeAverage(String type) {
    final typeGrades = grades.where((g) => g.type.name == type && g.numericValue != null).toList();
    if (typeGrades.isEmpty) return 0.0;

    double total = 0;
    double maxTotal = 0;
    for (final grade in typeGrades) {
      total += grade.numericValue!;
      maxTotal += grade.maxPoints;
    }

    return maxTotal > 0 ? (total / maxTotal) * 100 : 0.0;
  }

  Color _getAverageColor(double average) {
    if (average >= 90) return Colors.green;
    if (average >= 80) return Colors.lightGreen;
    if (average >= 70) return Colors.orange;
    if (average >= 60) return Colors.deepOrange;
    return Colors.red;
  }

  Color _getPassingRateColor(double rate) {
    if (rate >= 0.9) return Colors.green;
    if (rate >= 0.8) return Colors.lightGreen;
    if (rate >= 0.7) return Colors.orange;
    if (rate >= 0.6) return Colors.deepOrange;
    return Colors.red;
  }

  Color _getGradeColor(String grade) {
    switch (grade.toUpperCase()) {
      case 'A':
      case 'A+':
      case 'A-':
        return Colors.green;
      case 'B':
      case 'B+':
      case 'B-':
        return Colors.lightGreen;
      case 'C':
      case 'C+':
      case 'C-':
        return Colors.orange;
      case 'D':
      case 'D+':
      case 'D-':
        return Colors.deepOrange;
      case 'F':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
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
      default:
        return Colors.grey;
    }
  }

  String _getTypeDisplayName(String type) {
    switch (type.toLowerCase()) {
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
      default:
        return type;
    }
  }
}