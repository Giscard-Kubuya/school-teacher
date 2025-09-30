import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';

class EducationList extends StatelessWidget {
  final List<Education> education;
  final ValueChanged<List<Education>>? onEducationChanged;
  final bool isReadOnly;

  const EducationList({
    super.key,
    required this.education,
    this.onEducationChanged,
    this.isReadOnly = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (education.isEmpty) {
      return _buildEmptyState(theme);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Formation académique',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: education.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return _buildEducationCard(education[index], theme);
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune formation renseignée',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez votre parcours académique',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEducationCard(Education edu, ThemeData theme) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getDegreeColor(edu.degree).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getDegreeIcon(edu.degree),
                    color: _getDegreeColor(edu.degree),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        edu.degree,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (edu.fieldOfStudy?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(
                          edu.fieldOfStudy!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.school,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              edu.institution,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (edu.graduationDate != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatDate(edu.graduationDate!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            // Additional details
            if (edu.gpa != null ||
                edu.honors?.isNotEmpty == true ||
                edu.thesis?.isNotEmpty == true ||
                edu.supervisor?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (edu.gpa != null && edu.honors?.isNotEmpty == true)
                      _buildDetailRow(
                        Icons.star,
                        'Mention',
                        '${edu.honors} (${edu.gpa}/4.0)',
                        theme,
                      )
                    else if (edu.gpa != null)
                      _buildDetailRow(
                        Icons.grade,
                        'Note moyenne',
                        '${edu.gpa}/4.0',
                        theme,
                      )
                    else if (edu.honors?.isNotEmpty == true)
                      _buildDetailRow(
                        Icons.star,
                        'Mention',
                        edu.honors!,
                        theme,
                      ),

                    if (edu.thesis?.isNotEmpty == true) ...[
                      if (edu.gpa != null || edu.honors?.isNotEmpty == true)
                        const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.article,
                        'Thèse',
                        edu.thesis!,
                        theme,
                      ),
                    ],

                    if (edu.supervisor?.isNotEmpty == true) ...[
                      if (edu.gpa != null ||
                          edu.honors?.isNotEmpty == true ||
                          edu.thesis?.isNotEmpty == true)
                        const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.person,
                        'Directeur de thèse',
                        edu.supervisor!,
                        theme,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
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
    );
  }

  IconData _getDegreeIcon(String degree) {
    final lowerDegree = degree.toLowerCase();

    if (lowerDegree.contains('ph.d') || lowerDegree.contains('doctorat')) {
      return Icons.psychology;
    } else if (lowerDegree.contains('m.s') ||
               lowerDegree.contains('master') ||
               lowerDegree.contains('m.a')) {
      return Icons.school;
    } else if (lowerDegree.contains('b.s') ||
               lowerDegree.contains('bachelor') ||
               lowerDegree.contains('b.a') ||
               lowerDegree.contains('licence')) {
      return Icons.grade;
    } else {
      return Icons.bookmark;
    }
  }

  Color _getDegreeColor(String degree) {
    final lowerDegree = degree.toLowerCase();

    if (lowerDegree.contains('ph.d') || lowerDegree.contains('doctorat')) {
      return Colors.purple;
    } else if (lowerDegree.contains('m.s') ||
               lowerDegree.contains('master') ||
               lowerDegree.contains('m.a')) {
      return Colors.blue;
    } else if (lowerDegree.contains('b.s') ||
               lowerDegree.contains('bachelor') ||
               lowerDegree.contains('b.a') ||
               lowerDegree.contains('licence')) {
      return Colors.green;
    } else {
      return Colors.orange;
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      '', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
      'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'
    ];

    return '${months[date.month]} ${date.year}';
  }
}