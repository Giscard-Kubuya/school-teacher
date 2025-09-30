import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';
import 'grade_card.dart';

class GradeListView extends StatelessWidget {
  final List<Grade> grades;
  final Function(Grade) onGradeTap;
  final Function(Grade)? onEdit;
  final Function(Grade)? onDelete;
  final Function(List<Grade>)? onPublish;
  final bool isDetailed;

  const GradeListView({
    super.key,
    required this.grades,
    required this.onGradeTap,
    this.onEdit,
    this.onDelete,
    this.onPublish,
    this.isDetailed = false,
  });

  @override
  Widget build(BuildContext context) {
    if (grades.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.grade_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Aucune note trouvée',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Ajoutez votre première note pour commencer',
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
      child: Column(
        children: [
          if (onPublish != null) _buildBulkActions(context),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: grades.length,
              itemBuilder: (context, index) {
                final grade = grades[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GradeCard(
                    grade: grade,
                    onTap: () => onGradeTap(grade),
                    onEdit: onEdit != null ? () => onEdit!(grade) : null,
                    onDelete: onDelete != null ? () => onDelete!(grade) : null,
                    isDetailed: isDetailed,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActions(BuildContext context) {
    final draftGrades = grades.where((g) => g.status == GradeStatus.draft).toList();

    if (draftGrades.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            '${draftGrades.length} draft grade(s)',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => onPublish!(draftGrades),
            icon: const Icon(Icons.publish, size: 16),
            label: const Text('Tout Publier'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class GradeGridView extends StatelessWidget {
  final List<Grade> grades;
  final Function(Grade) onGradeTap;
  final Function(Grade)? onEdit;
  final Function(Grade)? onDelete;
  final int crossAxisCount;

  const GradeGridView({
    super.key,
    required this.grades,
    required this.onGradeTap,
    this.onEdit,
    this.onDelete,
    this.crossAxisCount = 2,
  });

  @override
  Widget build(BuildContext context) {
    if (grades.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.grade_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Aucune note trouvée',
              style: TextStyle(
                fontSize: 18,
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
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.8,
        ),
        itemCount: grades.length,
        itemBuilder: (context, index) {
          final grade = grades[index];
          return GradeCard(
            grade: grade,
            onTap: () => onGradeTap(grade),
            onEdit: onEdit != null ? () => onEdit!(grade) : null,
            onDelete: onDelete != null ? () => onDelete!(grade) : null,
            isCompact: true,
          );
        },
      ),
    );
  }
}