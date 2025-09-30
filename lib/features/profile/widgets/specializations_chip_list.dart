import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';

class SpecializationsChipList extends StatelessWidget {
  final List<TeacherSpecialization> specializations;
  final bool isReadOnly;
  final ValueChanged<List<TeacherSpecialization>>? onChanged;

  const SpecializationsChipList({
    super.key,
    required this.specializations,
    this.isReadOnly = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (specializations.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: theme.colorScheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              'Aucune spécialisation renseignée',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: specializations.map((specialization) {
        return _buildSpecializationChip(specialization, theme);
      }).toList(),
    );
  }

  Widget _buildSpecializationChip(TeacherSpecialization specialization, ThemeData theme) {
    final specializationInfo = _getSpecializationInfo(specialization);

    if (isReadOnly) {
      return Chip(
        avatar: Icon(
          specializationInfo.icon,
          size: 18,
          color: specializationInfo.color,
        ),
        label: Text(
          specializationInfo.name,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: specializationInfo.color,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: specializationInfo.color.withValues(alpha: 0.1),
        side: BorderSide(
          color: specializationInfo.color.withValues(alpha: 0.3),
        ),
      );
    } else {
      return FilterChip(
        avatar: Icon(
          specializationInfo.icon,
          size: 18,
          color: specializationInfo.color,
        ),
        label: Text(
          specializationInfo.name,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: specializationInfo.color,
            fontWeight: FontWeight.w500,
          ),
        ),
        selected: true,
        onSelected: (selected) {
          if (!selected) {
            final newList = List<TeacherSpecialization>.from(specializations);
            newList.remove(specialization);
            onChanged?.call(newList);
          }
        },
        selectedColor: specializationInfo.color.withValues(alpha: 0.1),
        checkmarkColor: specializationInfo.color,
        side: BorderSide(
          color: specializationInfo.color.withValues(alpha: 0.3),
        ),
      );
    }
  }

  SpecializationInfo _getSpecializationInfo(TeacherSpecialization specialization) {
    switch (specialization) {
      case TeacherSpecialization.mathematics:
        return const SpecializationInfo(
          name: 'Mathématiques',
          icon: Icons.calculate,
          color: Colors.blue,
        );
      case TeacherSpecialization.physics:
        return const SpecializationInfo(
          name: 'Physique',
          icon: Icons.science,
          color: Colors.purple,
        );
      case TeacherSpecialization.chemistry:
        return const SpecializationInfo(
          name: 'Chimie',
          icon: Icons.biotech,
          color: Colors.green,
        );
      case TeacherSpecialization.biology:
        return const SpecializationInfo(
          name: 'Biologie',
          icon: Icons.local_florist,
          color: Colors.lightGreen,
        );
      case TeacherSpecialization.computerScience:
        return const SpecializationInfo(
          name: 'Informatique',
          icon: Icons.computer,
          color: Colors.indigo,
        );
      case TeacherSpecialization.engineering:
        return const SpecializationInfo(
          name: 'Ingénierie',
          icon: Icons.engineering,
          color: Colors.orange,
        );
      case TeacherSpecialization.literature:
        return const SpecializationInfo(
          name: 'Littérature',
          icon: Icons.menu_book,
          color: Colors.brown,
        );
      case TeacherSpecialization.history:
        return const SpecializationInfo(
          name: 'Histoire',
          icon: Icons.history_edu,
          color: Colors.amber,
        );
      case TeacherSpecialization.geography:
        return const SpecializationInfo(
          name: 'Géographie',
          icon: Icons.public,
          color: Colors.teal,
        );
      case TeacherSpecialization.economics:
        return const SpecializationInfo(
          name: 'Économie',
          icon: Icons.trending_up,
          color: Colors.red,
        );
      case TeacherSpecialization.business:
        return const SpecializationInfo(
          name: 'Commerce',
          icon: Icons.business,
          color: Colors.deepOrange,
        );
      case TeacherSpecialization.psychology:
        return const SpecializationInfo(
          name: 'Psychologie',
          icon: Icons.psychology,
          color: Colors.pink,
        );
      case TeacherSpecialization.sociology:
        return const SpecializationInfo(
          name: 'Sociologie',
          icon: Icons.groups,
          color: Colors.cyan,
        );
      case TeacherSpecialization.philosophy:
        return const SpecializationInfo(
          name: 'Philosophie',
          icon: Icons.lightbulb,
          color: Colors.deepPurple,
        );
      case TeacherSpecialization.arts:
        return const SpecializationInfo(
          name: 'Arts',
          icon: Icons.palette,
          color: Colors.pinkAccent,
        );
      case TeacherSpecialization.music:
        return const SpecializationInfo(
          name: 'Musique',
          icon: Icons.music_note,
          color: Colors.blueAccent,
        );
      case TeacherSpecialization.physicalEducation:
        return const SpecializationInfo(
          name: 'Éducation physique',
          icon: Icons.sports,
          color: Colors.green,
        );
      case TeacherSpecialization.languages:
        return const SpecializationInfo(
          name: 'Langues',
          icon: Icons.language,
          color: Colors.teal,
        );
      case TeacherSpecialization.other:
        return const SpecializationInfo(
          name: 'Autre',
          icon: Icons.more_horiz,
          color: Colors.grey,
        );
    }
  }
}

class SpecializationInfo {
  final String name;
  final IconData icon;
  final Color color;

  const SpecializationInfo({
    required this.name,
    required this.icon,
    required this.color,
  });
}