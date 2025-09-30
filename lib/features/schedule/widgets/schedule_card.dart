import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';

class ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDetailed;
  final bool isCompact;

  const ScheduleCard({
    Key? key,
    required this.schedule,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.isDetailed = false,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 16,
        vertical: isCompact ? 4 : 8,
      ),
      elevation: isDetailed ? 0 : 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _getTypeColor().withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(isCompact ? 12 : 16),
            child: isDetailed ? _buildDetailedView(context) : _buildCompactView(context),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactView(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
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
                    schedule.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (schedule.courseName != null)
                    Text(
                      schedule.courseName!,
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
                _buildStatusChip(context),
                const SizedBox(height: 4),
                _buildTypeChip(context),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.access_time, size: 16, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              schedule.timeDisplay,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 16),
            if (schedule.location != null) ...[
              Icon(Icons.location_on, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  schedule.location!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        if (!isCompact) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.schedule, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                schedule.durationDisplay,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (schedule.hasParticipantLimit) ...[
                Icon(Icons.people, size: 16, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  '${schedule.currentParticipants}/${schedule.maxParticipants}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDetailedView(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getTypeColor().withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getTypeIcon(),
                  color: _getTypeColor(),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.title,
                      style: theme.textTheme.headlineSmall,
                    ),
                    if (schedule.courseName != null)
                      Text(
                        schedule.courseName!,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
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
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Modifier'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: Colors.red),
                      title: Text('Supprimer'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Status and Type
          Row(
            children: [
              _buildStatusChip(context),
              const SizedBox(width: 8),
              _buildTypeChip(context),
              const SizedBox(width: 8),
              _buildPriorityChip(context),
            ],
          ),
          const SizedBox(height: 24),

          // Time and Duration
          _buildDetailSection(
            context,
            'Planning',
            [
              _buildDetailRow(context, 'Date', schedule.dateDisplay),
              _buildDetailRow(context, 'Heure', schedule.timeDisplay),
              _buildDetailRow(context, 'Durée', schedule.durationDisplay),
              if (schedule.location != null)
                _buildDetailRow(context, 'Lieu', schedule.location!),
            ],
          ),
          const SizedBox(height: 16),

          // Description
          if (schedule.description != null && schedule.description!.isNotEmpty) ...[
            _buildDetailSection(
              context,
              'Description',
              [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    schedule.description!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Participants
          if (schedule.hasParticipantLimit) ...[
            _buildDetailSection(
              context,
              'Participants',
              [
                _buildDetailRow(context, 'Actuel', '${schedule.currentParticipants}'),
                _buildDetailRow(context, 'Maximum', '${schedule.maxParticipants}'),
                _buildDetailRow(context, 'Disponibilité',
                  schedule.isFullyBooked ? 'Complet' : '${schedule.maxParticipants! - schedule.currentParticipants} places restantes'),
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: schedule.participantPercentage / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        color: schedule.isFullyBooked
                          ? Colors.red
                          : theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Meeting URL
          if (schedule.meetingUrl != null && schedule.meetingUrl!.isNotEmpty) ...[
            _buildDetailSection(
              context,
              'Réunion',
              [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.video_call, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          schedule.meetingUrl!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.blue,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          // TODO: Copy to clipboard
                        },
                        icon: const Icon(Icons.copy, color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Notes
          if (schedule.notes != null && schedule.notes!.isNotEmpty) ...[
            _buildDetailSection(
              context,
              'Notes',
              [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    schedule.notes!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Recurrence
          if (schedule.isRecurring && schedule.recurrencePattern != null) ...[
            _buildDetailSection(
              context,
              'Récurrence',
              [
                _buildDetailRow(context, 'Modèle', schedule.recurrencePattern!.displayName),
                if (schedule.recurrencePattern!.endDate != null)
                  _buildDetailRow(context, 'Jusqu\'au',
                    schedule.recurrencePattern!.endDate!.toString().split(' ')[0]),
                if (schedule.recurrencePattern!.occurrences != null)
                  _buildDetailRow(context, 'Occurrences', '${schedule.recurrencePattern!.occurrences}'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailSection(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context) {
    final color = _getStatusColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getStatusIcon(), size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            schedule.statusDisplayName,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(BuildContext context) {
    final color = _getTypeColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        schedule.typeDisplayName,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildPriorityChip(BuildContext context) {
    final color = _getPriorityColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getPriorityIcon(), size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            schedule.priorityDisplayName,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor() {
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

  IconData _getTypeIcon() {
    switch (schedule.type) {
      case ScheduleType.lecture:
        return Icons.school;
      case ScheduleType.lab:
        return Icons.science;
      case ScheduleType.tutorial:
        return Icons.group;
      case ScheduleType.exam:
        return Icons.quiz;
      case ScheduleType.meeting:
        return Icons.meeting_room;
      case ScheduleType.seminar:
        return Icons.campaign;
      case ScheduleType.consultation:
        return Icons.support_agent;
      case ScheduleType.conference:
        return Icons.video_call;
      case ScheduleType.workshop:
        return Icons.construction;
      case ScheduleType.break_time:
        return Icons.free_breakfast;
      case ScheduleType.office_hours:
        return Icons.door_front_door;
      case ScheduleType.other:
        return Icons.event;
    }
  }

  Color _getStatusColor() {
    switch (schedule.status) {
      case ScheduleStatus.scheduled:
        return Colors.blue;
      case ScheduleStatus.inProgress:
        return Colors.green;
      case ScheduleStatus.completed:
        return Colors.grey;
      case ScheduleStatus.cancelled:
        return Colors.red;
      case ScheduleStatus.postponed:
        return Colors.orange;
    }
  }

  IconData _getStatusIcon() {
    switch (schedule.status) {
      case ScheduleStatus.scheduled:
        return Icons.schedule;
      case ScheduleStatus.inProgress:
        return Icons.play_circle;
      case ScheduleStatus.completed:
        return Icons.check_circle;
      case ScheduleStatus.cancelled:
        return Icons.cancel;
      case ScheduleStatus.postponed:
        return Icons.pause_circle;
    }
  }

  Color _getPriorityColor() {
    switch (schedule.priority) {
      case SchedulePriority.low:
        return Colors.grey;
      case SchedulePriority.medium:
        return Colors.blue;
      case SchedulePriority.high:
        return Colors.orange;
      case SchedulePriority.urgent:
        return Colors.red;
    }
  }

  IconData _getPriorityIcon() {
    switch (schedule.priority) {
      case SchedulePriority.low:
        return Icons.keyboard_arrow_down;
      case SchedulePriority.medium:
        return Icons.remove;
      case SchedulePriority.high:
        return Icons.keyboard_arrow_up;
      case SchedulePriority.urgent:
        return Icons.priority_high;
    }
  }
}