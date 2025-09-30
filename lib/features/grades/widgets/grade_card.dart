import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';

class GradeCard extends StatelessWidget {
  final Grade grade;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDetailed;
  final bool isCompact;

  const GradeCard({
    super.key,
    required this.grade,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.isDetailed = false,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isDetailed) {
      return _buildDetailedCard(context, theme);
    }

    if (isCompact) {
      return _buildCompactCard(context, theme);
    }

    return _buildStandardCard(context, theme);
  }

  Widget _buildStandardCard(BuildContext context, ThemeData theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _getTypeColor().withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getTypeColor(),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            grade.studentName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (grade.assignmentName != null)
                            Text(
                              grade.assignmentName!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildGradeChip(theme),
                        const SizedBox(height: 4),
                        _buildStatusChip(theme),
                      ],
                    ),
                    _buildActionsMenu(context, theme),
                  ],
                ),
                const SizedBox(height: 12),
                _buildGradeTypes(context, theme),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.school, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      grade.courseName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.category, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      grade.category ?? 'Non Catégorisé',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.schedule, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(grade.updatedAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCard(BuildContext context, ThemeData theme) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getTypeColor().withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getTypeIcon(),
                      size: 16,
                      color: _getTypeColor(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      grade.studentName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (grade.assignmentName != null)
                Text(
                  grade.assignmentName!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              _buildGradeChip(theme),
              const Spacer(),
              Row(
                children: [
                  _buildStatusChip(theme, isSmall: true),
                  const Spacer(),
                  Text(
                    _formatDate(grade.updatedAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedCard(BuildContext context, ThemeData theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailedHeader(context, theme),
          const SizedBox(height: 16),
          _buildDetailedContent(context, theme),
          const SizedBox(height: 16),
          _buildDetailedMetadata(context, theme),
        ],
      ),
    );
  }

  Widget _buildDetailedHeader(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _getTypeColor().withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getTypeIcon(),
            size: 24,
            color: _getTypeColor(),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                grade.studentName,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (grade.assignmentName != null)
                Text(
                  grade.assignmentName!,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        _buildGradeChip(theme),
        _buildActionsMenu(context, theme),
      ],
    );
  }

  Widget _buildDetailedContent(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (grade.feedback != null) ...[
          Text(
            'Retour',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              grade.feedback!,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (grade.attachments.isNotEmpty) ...[
          Text(
            'Pièces Jointes',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: grade.attachments.map((attachment) {
              return Chip(
                avatar: const Icon(Icons.attachment, size: 16),
                label: Text(attachment),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildDetailedMetadata(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Détails',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        _buildDetailRow('Type', grade.typeDisplayName, theme),
        _buildDetailRow('Cours', grade.courseName, theme),
        _buildDetailRow('Points', '${grade.numericValue?.toStringAsFixed(1) ?? 'N/A'}/${grade.maxPoints.toStringAsFixed(1)}', theme),
        _buildDetailRow('Pourcentage', '${grade.percentage.toStringAsFixed(1)}%', theme),
        _buildDetailRow('Note Littérale', grade.letterDisplayName, theme),
        _buildDetailRow('Statut', grade.statusDisplayName, theme),
        if (grade.category != null)
          _buildDetailRow('Catégorie', grade.category!, theme),
        if (grade.weight != null)
          _buildDetailRow('Poids', '${(grade.weight! * 100).toStringAsFixed(1)}%', theme),
        if (grade.isLate)
          _buildDetailRow('Soumission en Retard', 'Oui', theme),
        if (grade.isExtraCredit)
          _buildDetailRow('Crédit Supplémentaire', 'Oui', theme),
        _buildDetailRow('Créé', _formatDateTime(grade.createdAt), theme),
        _buildDetailRow('Mis à Jour', _formatDateTime(grade.updatedAt), theme),
        if (grade.gradedAt != null)
          _buildDetailRow('Noté', _formatDateTime(grade.gradedAt!), theme),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsMenu(BuildContext context, ThemeData theme) {
    if (!_hasActions()) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            onEdit?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (context) => [
        if (onEdit != null)
          const PopupMenuItem(
            value: 'edit',
            child: ListTile(
              leading: Icon(Icons.edit),
              title: Text('Modifier'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (onDelete != null)
          const PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: Text('Supprimer'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }

  Widget _buildGradeTypes(BuildContext context, ThemeData theme) {
    final types = [
      {'name': grade.typeDisplayName, 'count': 1},
      if (grade.isExtraCredit) {'name': 'Crédit Supplémentaire', 'count': 1},
      if (grade.isLate) {'name': 'En Retard', 'count': 1},
    ];

    return Row(
      children: [
        for (int i = 0; i < types.length; i++) ...[
          Text(
            '${types[i]['name']}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: _getTypeColor(),
              fontWeight: FontWeight.w500,
            ),
          ),
          if (i < types.length - 1) ...[
            const SizedBox(width: 8),
            Text(
              '|',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildGradeChip(ThemeData theme, {bool isSmall = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 8,
        vertical: isSmall ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: grade.gradeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: grade.gradeColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        grade.displayValue,
        style: theme.textTheme.labelSmall?.copyWith(
          color: grade.gradeColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStatusChip(ThemeData theme, {bool isSmall = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 8,
        vertical: isSmall ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: grade.statusColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        grade.statusDisplayName,
        style: (isSmall ? theme.textTheme.labelSmall : theme.textTheme.labelSmall)?.copyWith(
          color: grade.statusColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Color _getTypeColor() {
    switch (grade.type) {
      case GradeType.assignment:
        return Colors.blue;
      case GradeType.quiz:
        return Colors.green;
      case GradeType.exam:
        return Colors.red;
      case GradeType.project:
        return Colors.purple;
      case GradeType.participation:
        return Colors.orange;
      case GradeType.homework:
        return Colors.teal;
      case GradeType.lab:
        return Colors.indigo;
      case GradeType.midterm:
        return Colors.deepOrange;
      case GradeType.final_exam:
        return Colors.brown;
      case GradeType.extra_credit:
        return Colors.amber;
      case GradeType.attendance:
        return Colors.cyan;
      case GradeType.presentation:
        return Colors.pink;
      case GradeType.discussion:
        return Colors.lime;
      case GradeType.portfolio:
        return Colors.deepPurple;
      case GradeType.other:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon() {
    switch (grade.type) {
      case GradeType.assignment:
        return Icons.assignment;
      case GradeType.quiz:
        return Icons.quiz;
      case GradeType.exam:
        return Icons.school;
      case GradeType.project:
        return Icons.work;
      case GradeType.participation:
        return Icons.forum;
      case GradeType.homework:
        return Icons.home_work;
      case GradeType.lab:
        return Icons.science;
      case GradeType.midterm:
        return Icons.book;
      case GradeType.final_exam:
        return Icons.school;
      case GradeType.extra_credit:
        return Icons.star;
      case GradeType.attendance:
        return Icons.check_circle;
      case GradeType.presentation:
        return Icons.present_to_all;
      case GradeType.discussion:
        return Icons.chat;
      case GradeType.portfolio:
        return Icons.folder;
      case GradeType.other:
        return Icons.grade;
    }
  }

  bool _hasActions() {
    return onEdit != null || onDelete != null;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}