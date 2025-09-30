import 'package:flutter/material.dart';
import '../../../core/models/assignment.dart';

class AssignmentCard extends StatelessWidget {
  final Assignment assignment;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onViewSubmissions;
  final bool isDetailed;
  final bool isCompact;

  const AssignmentCard({
    super.key,
    required this.assignment,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onViewSubmissions,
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
                            assignment.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (assignment.courseName != null)
                            Text(
                              assignment.courseName!,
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
                        _buildStatusChip(theme),
                        const SizedBox(height: 4),
                        _buildPriorityChip(theme, isSmall: true),
                      ],
                    ),
                    _buildActionsMenu(context, theme),
                  ],
                ),
                const SizedBox(height: 12),
                _buildAssignmentTypes(context, theme),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      assignment.dueDateDisplay,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _getDueDateColor(theme),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.grade, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      '${assignment.maxPoints.toInt()} pts',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.timer_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      assignment.estimatedTimeDisplay,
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
              _buildCompactHeader(context, theme),
              const SizedBox(height: 8),
              _buildCompactContent(context, theme),
              const Spacer(),
              _buildCompactFooter(context, theme),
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

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        _buildTypeIcon(theme),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                assignment.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (assignment.courseName != null) ...[
                const SizedBox(height: 2),
                Text(
                  assignment.courseName!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        _buildStatusChip(theme),
      ],
    );
  }

  Widget _buildCompactHeader(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        _buildTypeIcon(theme, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            assignment.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailedHeader(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildTypeIcon(theme, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                assignment.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            _buildStatusChip(theme),
            _buildActionsMenu(context, theme),
          ],
        ),
        if (assignment.courseName != null) ...[
          const SizedBox(height: 8),
          Text(
            assignment.courseName!,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContent(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (assignment.description != null) ...[
          Text(
            assignment.description!,
            style: theme.textTheme.bodyMedium,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
        ],
        _buildMetadataRow(context, theme),
      ],
    );
  }

  Widget _buildCompactContent(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (assignment.courseName != null)
          Text(
            assignment.courseName!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: 4),
        Text(
          assignment.dueDateDisplay,
          style: theme.textTheme.bodySmall?.copyWith(
            color: _getDueDateColor(theme),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailedContent(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (assignment.description != null) ...[
          Text(
            'Description',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            assignment.description!,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
        ],
        if (assignment.instructions != null) ...[
          Text(
            'Instructions',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            assignment.instructions!,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildFooter(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Icon(
          Icons.schedule,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          assignment.dueDateDisplay,
          style: theme.textTheme.bodySmall?.copyWith(
            color: _getDueDateColor(theme),
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        _buildPriorityChip(theme),
      ],
    );
  }

  Widget _buildCompactFooter(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        _buildPriorityChip(theme, isSmall: true),
        const Spacer(),
        Text(
          '${assignment.maxPoints.toInt()}pts',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMetadataRow(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Icon(
          Icons.timer_outlined,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          assignment.estimatedTimeDisplay,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 16),
        Icon(
          Icons.grade,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          '${assignment.maxPoints.toInt()} pts',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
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
        _buildDetailRow('Type', assignment.typeDisplayName, theme),
        _buildDetailRow('Points', '${assignment.maxPoints.toInt()}', theme),
        _buildDetailRow('Temps Estimé', assignment.estimatedTimeDisplay, theme),
        _buildDetailRow('Date d\'Échéance', assignment.dueDateDisplay, theme),
        _buildDetailRow('Priorité', assignment.priorityDisplayName, theme),
        if (assignment.allowLateSubmissions)
          _buildDetailRow('Soumissions en Retard', 'Autorisées', theme),
        if (assignment.latePenaltyPercentage != null)
          _buildDetailRow('Pénalité pour Retard', '${assignment.latePenaltyPercentage}%', theme),
        if (assignment.tags.isNotEmpty)
          _buildDetailRow('Étiquettes', assignment.tags.join(', '), theme),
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

  Widget _buildTypeIcon(ThemeData theme, {double size = 20}) {
    IconData iconData;
    Color color;

    switch (assignment.type) {
      case AssignmentType.quiz:
        iconData = Icons.quiz;
        color = Colors.blue;
        break;
      case AssignmentType.exam:
        iconData = Icons.school;
        color = Colors.red;
        break;
      case AssignmentType.project:
        iconData = Icons.work;
        color = Colors.purple;
        break;
      case AssignmentType.homework:
        iconData = Icons.assignment;
        color = Colors.green;
        break;
      case AssignmentType.essay:
        iconData = Icons.edit;
        color = Colors.orange;
        break;
      case AssignmentType.lab:
        iconData = Icons.science;
        color = Colors.teal;
        break;
      case AssignmentType.presentation:
        iconData = Icons.present_to_all;
        color = Colors.indigo;
        break;
      case AssignmentType.discussion:
        iconData = Icons.forum;
        color = Colors.brown;
        break;
      case AssignmentType.group_work:
        iconData = Icons.group;
        color = Colors.cyan;
        break;
      case AssignmentType.research:
        iconData = Icons.search;
        color = Colors.pink;
        break;
      case AssignmentType.coding:
        iconData = Icons.code;
        color = Colors.deepPurple;
        break;
      default:
        iconData = Icons.assignment;
        color = Colors.grey;
    }

    return Container(
      padding: EdgeInsets.all(size * 0.3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        iconData,
        size: size,
        color: color,
      ),
    );
  }

  Widget _buildStatusChip(ThemeData theme) {
    Color backgroundColor;
    Color textColor;

    switch (assignment.status) {
      case AssignmentStatus.draft:
        backgroundColor = Colors.grey.withOpacity(0.2);
        textColor = Colors.grey.shade700;
        break;
      case AssignmentStatus.published:
        backgroundColor = Colors.blue.withOpacity(0.2);
        textColor = Colors.blue.shade700;
        break;
      case AssignmentStatus.active:
        backgroundColor = Colors.green.withOpacity(0.2);
        textColor = Colors.green.shade700;
        break;
      case AssignmentStatus.grading:
        backgroundColor = Colors.orange.withOpacity(0.2);
        textColor = Colors.orange.shade700;
        break;
      case AssignmentStatus.graded:
        backgroundColor = Colors.purple.withOpacity(0.2);
        textColor = Colors.purple.shade700;
        break;
      case AssignmentStatus.completed:
        backgroundColor = Colors.teal.withOpacity(0.2);
        textColor = Colors.teal.shade700;
        break;
      case AssignmentStatus.archived:
        backgroundColor = Colors.grey.withOpacity(0.2);
        textColor = Colors.grey.shade600;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        assignment.statusDisplayName,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPriorityChip(ThemeData theme, {bool isSmall = false}) {
    Color backgroundColor;
    Color textColor;

    switch (assignment.priority) {
      case AssignmentPriority.low:
        backgroundColor = Colors.green.withOpacity(0.2);
        textColor = Colors.green.shade700;
        break;
      case AssignmentPriority.medium:
        backgroundColor = Colors.yellow.withOpacity(0.2);
        textColor = Colors.yellow.shade700;
        break;
      case AssignmentPriority.high:
        backgroundColor = Colors.orange.withOpacity(0.2);
        textColor = Colors.orange.shade700;
        break;
      case AssignmentPriority.urgent:
        backgroundColor = Colors.red.withOpacity(0.2);
        textColor = Colors.red.shade700;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 8,
        vertical: isSmall ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        assignment.priorityDisplayName,
        style: (isSmall ? theme.textTheme.labelSmall : theme.textTheme.labelSmall)?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildActionsMenu(BuildContext context, ThemeData theme) {
    if (!_hasActions()) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (value) {
        switch (value) {
          case 'submissions':
            onViewSubmissions?.call();
            break;
          case 'edit':
            onEdit?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (context) => [
        if (onViewSubmissions != null)
          const PopupMenuItem(
            value: 'submissions',
            child: ListTile(
              leading: Icon(Icons.grading),
              title: Text('Voir les Soumissions'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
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

  bool _hasActions() {
    return onEdit != null || onDelete != null || onViewSubmissions != null;
  }

  Widget _buildAssignmentTypes(BuildContext context, ThemeData theme) {
    final types = [
      {'name': assignment.typeDisplayName, 'count': 1},
      if (assignment.enablePeerReview) {'name': 'Évaluation par les Pairs', 'count': 1},
      if (assignment.allowMultipleAttempts) {'name': 'Tentatives Multiples', 'count': 1},
    ];

    return Row(
      children: [
        for (int i = 0; i < types.length; i++) ...
          [
            Text(
              '${types[i]['name']}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: _getTypeColor(),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (i < types.length - 1) ...
              [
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

  Color _getTypeColor() {
    switch (assignment.type) {
      case AssignmentType.quiz:
        return Colors.blue;
      case AssignmentType.exam:
        return Colors.red;
      case AssignmentType.project:
        return Colors.purple;
      case AssignmentType.homework:
        return Colors.green;
      case AssignmentType.essay:
        return Colors.orange;
      case AssignmentType.lab:
        return Colors.teal;
      case AssignmentType.presentation:
        return Colors.indigo;
      case AssignmentType.discussion:
        return Colors.brown;
      case AssignmentType.group_work:
        return Colors.cyan;
      case AssignmentType.research:
        return Colors.pink;
      case AssignmentType.coding:
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }

  Color _getDueDateColor(ThemeData theme) {
    if (assignment.isOverdue) {
      return Colors.red;
    } else if (assignment.isDueToday) {
      return Colors.orange;
    } else if (assignment.isDueSoon) {
      return Colors.amber.shade700;
    } else {
      return theme.colorScheme.onSurfaceVariant;
    }
  }
}