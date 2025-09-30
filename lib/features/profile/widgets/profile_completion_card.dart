import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';

class ProfileCompletionCard extends StatelessWidget {
  final TeacherWithProfile? teacherWithProfile;
  final TeacherProfile? profile; // Keep for backward compatibility

  const ProfileCompletionCard({
    super.key,
    this.teacherWithProfile,
    this.profile,
  }) : assert(teacherWithProfile != null || profile != null, 'Either teacherWithProfile or profile must be provided');

  double get completionPercentage {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.completionPercentage;
    }
    return profile!.completionPercentage;
  }

  bool get hasBasicInfo {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.hasBasicInfo;
    }
    return profile!.hasBasicInfo;
  }

  String get primaryEmail {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.primaryEmail;
    }
    return profile!.primaryEmail;
  }

  String get primaryPhone {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.primaryPhone;
    }
    return profile!.primaryPhone;
  }

  List<String> get teachingSubjects {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.teachingSubjects;
    }
    return profile!.teachingSubjects;
  }

  List<dynamic> get specializations {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.specializations;
    }
    return profile!.specializations;
  }

  String? get personalStatement {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.personalStatement;
    }
    return profile!.personalStatement;
  }

  List<dynamic> get education {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.education;
    }
    return profile!.education;
  }

  List<dynamic> get experience {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.experience;
    }
    return profile!.experience;
  }

  String? get profileImageUrl {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.bestProfileImageUrl;
    }
    return profile!.profileImageUrl;
  }

  String? get officeLocation {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.officeLocation;
    }
    return profile!.officeLocation;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completion = completionPercentage;
    final isComplete = completion >= 100;

    Color progressColor;
    IconData statusIcon;
    String statusText;

    if (completion >= 80) {
      progressColor = Colors.green;
      statusIcon = Icons.check_circle;
      statusText = 'Profil complet';
    } else if (completion >= 60) {
      progressColor = Colors.orange;
      statusIcon = Icons.warning_rounded;
      statusText = 'Presque terminé';
    } else {
      progressColor = Colors.red;
      statusIcon = Icons.info;
      statusText = 'À compléter';
    }

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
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
              children: [
                Icon(
                  statusIcon,
                  color: progressColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Complétion du profil',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${completion.round()}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: progressColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completion / 100,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 12),

            Text(
              statusText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: progressColor,
                fontWeight: FontWeight.w500,
              ),
            ),

            if (!isComplete) ...[
              const SizedBox(height: 16),
              _buildMissingSections(theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMissingSections(ThemeData theme) {
    final missingSections = <String>[];

    if (!hasBasicInfo) {
      missingSections.add('Informations de base');
    }

    if (primaryEmail.isEmpty) {
      missingSections.add('Email principal');
    }

    if (primaryPhone.isEmpty) {
      missingSections.add('Téléphone');
    }

    if (teachingSubjects.isEmpty) {
      missingSections.add('Matières enseignées');
    }

    if (specializations.isEmpty) {
      missingSections.add('Spécialisations');
    }

    if (personalStatement?.isEmpty != false) {
      missingSections.add('Déclaration personnelle');
    }

    if (education.isEmpty) {
      missingSections.add('Formation');
    }

    if (experience.isEmpty) {
      missingSections.add('Expérience');
    }

    if (profileImageUrl?.isEmpty != false) {
      missingSections.add('Photo de profil');
    }

    if (officeLocation?.isEmpty != false) {
      missingSections.add('Bureau');
    }

    if (missingSections.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sections manquantes:',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: missingSections.take(5).map((section) {
            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                section,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontSize: 11,
                ),
              ),
            );
          }).toList(),
        ),
        if (missingSections.length > 5)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '+${missingSections.length - 5} autres sections',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }
}