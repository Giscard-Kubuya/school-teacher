import 'package:flutter/material.dart';
import '../../../core/models/assignment.dart';
import 'assignment_card.dart';

class AssignmentListView extends StatelessWidget {
  final List<Assignment> assignments;
  final Function(Assignment) onAssignmentTap;
  final Function(Assignment)? onEdit;
  final Function(Assignment)? onDelete;
  final Function(Assignment)? onViewSubmissions;
  final bool isDetailed;

  const AssignmentListView({
    Key? key,
    required this.assignments,
    required this.onAssignmentTap,
    this.onEdit,
    this.onDelete,
    this.onViewSubmissions,
    this.isDetailed = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (assignments.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Aucun devoir trouvé',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Créez votre premier devoir pour commencer',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Refresh will be handled by parent
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: assignments.length,
        itemBuilder: (context, index) {
          final assignment = assignments[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AssignmentCard(
              assignment: assignment,
              onTap: () => onAssignmentTap(assignment),
              onEdit: onEdit != null ? () => onEdit!(assignment) : null,
              onDelete: onDelete != null ? () => onDelete!(assignment) : null,
              onViewSubmissions: onViewSubmissions != null
                  ? () => onViewSubmissions!(assignment)
                  : null,
              isDetailed: isDetailed,
            ),
          );
        },
      ),
    );
  }
}

class AssignmentGridView extends StatelessWidget {
  final List<Assignment> assignments;
  final Function(Assignment) onAssignmentTap;
  final Function(Assignment)? onEdit;
  final Function(Assignment)? onDelete;
  final Function(Assignment)? onViewSubmissions;
  final int crossAxisCount;

  const AssignmentGridView({
    Key? key,
    required this.assignments,
    required this.onAssignmentTap,
    this.onEdit,
    this.onDelete,
    this.onViewSubmissions,
    this.crossAxisCount = 2,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (assignments.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Aucun devoir trouvé',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Refresh will be handled by parent
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.8,
        ),
        itemCount: assignments.length,
        itemBuilder: (context, index) {
          final assignment = assignments[index];
          return AssignmentCard(
            assignment: assignment,
            onTap: () => onAssignmentTap(assignment),
            onEdit: onEdit != null ? () => onEdit!(assignment) : null,
            onDelete: onDelete != null ? () => onDelete!(assignment) : null,
            onViewSubmissions: onViewSubmissions != null
                ? () => onViewSubmissions!(assignment)
                : null,
            isCompact: true,
          );
        },
      ),
    );
  }
}