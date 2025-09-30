import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';

class ProfileStatsGrid extends StatelessWidget {
  final TeacherWithProfile? teacherWithProfile;
  final TeacherProfile? profile; // Keep for backward compatibility

  const ProfileStatsGrid({
    super.key,
    this.teacherWithProfile,
    this.profile,
  }) : assert(teacherWithProfile != null || profile != null, 'Either teacherWithProfile or profile must be provided');

  // Helper getters to access data from either source
  double get completionPercentage {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.completionPercentage;
    }
    return profile!.completionPercentage;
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

  List<String> get publications {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.publications;
    }
    return profile!.publications;
  }

  List<String> get awards {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.awards;
    }
    return profile!.awards;
  }

  List<String> get certifications {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.certifications;
    }
    return profile!.certifications;
  }

  DateTime get createdAt {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.createdAt;
    }
    return profile!.createdAt;
  }

  DateTime get updatedAt {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.updatedAt;
    }
    return profile!.updatedAt;
  }

  bool get hasBasicInfo {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.hasBasicInfo;
    }
    return profile!.hasBasicInfo;
  }

  EmploymentStatus get employmentStatus {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.employmentStatus;
    }
    return profile!.employmentStatus;
  }

  String get primaryEmail {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.primaryEmail;
    }
    return profile!.primaryEmail;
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
    final stats = _buildStats();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistiques du profil',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: null,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
          ),
          itemCount: stats.length,
          itemBuilder: (context, index) {
            return _buildStatCard(stats[index], theme);
          },
        ),
        const SizedBox(height: 24),
        _buildCompletionChart(theme),
        const SizedBox(height: 24),
        _buildProfileOverview(theme),
      ],
    );
  }

  List<ProfileStat> _buildStats() {
    final yearsOfExperience = _calculateYearsOfExperience();

    return [
      ProfileStat(
        title: 'Formations',
        value: '${education.length}',
        icon: Icons.school,
        color: Colors.blue,
        subtitle: _getEducationSummary(),
      ),
      ProfileStat(
        title: 'Expériences',
        value: '${experience.length}',
        icon: Icons.work,
        color: Colors.green,
        subtitle: '$yearsOfExperience ans d\'expérience',
      ),
      ProfileStat(
        title: 'Matières',
        value: '${teachingSubjects.length}',
        icon: Icons.subject,
        color: Colors.orange,
        subtitle: 'Enseignées',
      ),
      ProfileStat(
        title: 'Spécialisations',
        value: '${specializations.length}',
        icon: Icons.stars,
        color: Colors.purple,
        subtitle: 'Domaines d\'expertise',
      ),
      ProfileStat(
        title: 'Publications',
        value: '${publications.length}',
        icon: Icons.article,
        color: Colors.red,
        subtitle: 'Articles publiés',
      ),
      ProfileStat(
        title: 'Récompenses',
        value: '${awards.length}',
        icon: Icons.emoji_events,
        color: Colors.amber,
        subtitle: 'Distinctions reçues',
      ),
      ProfileStat(
        title: 'Certifications',
        value: '${certifications.length}',
        icon: Icons.verified,
        color: Colors.teal,
        subtitle: 'Certifications obtenues',
      ),
      ProfileStat(
        title: 'Complétion',
        value: '${completionPercentage.round()}%',
        icon: Icons.pie_chart,
        color: _getCompletionColor(),
        subtitle: 'Du profil',
      ),
    ];
  }

  Widget _buildStatCard(ProfileStat stat, ThemeData theme) {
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
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: stat.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    stat.icon,
                    color: stat.color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.trending_up,
                  color: Colors.green,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              stat.value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: stat.color,
                fontWeight: null,
              ),
            ),
            Text(
              stat.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              stat.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionChart(ThemeData theme) {
    final completion = completionPercentage;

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
            Text(
              'Complétion du profil',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: null,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 120,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 120,
                              height: 120,
                              child: CircularProgressIndicator(
                                value: completion / 100,
                                strokeWidth: 8,
                                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _getCompletionColor(),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${completion.round()}%',
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: null,
                                    color: _getCompletionColor(),
                                  ),
                                ),
                                Text(
                                  'Complet',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _buildCompletionItems(theme),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCompletionItems(ThemeData theme) {
    final items = [
      CompletionItem(
        'Infos de base',
        hasBasicInfo,
        Icons.person,
      ),
      CompletionItem(
        'Contact',
        primaryEmail.isNotEmpty,
        Icons.email,
      ),
      CompletionItem(
        'Photo',
        profileImageUrl?.isNotEmpty == true,
        Icons.camera_alt,
      ),
      CompletionItem(
        'Formation',
        education.isNotEmpty,
        Icons.school,
      ),
      CompletionItem(
        'Expérience',
        experience.isNotEmpty,
        Icons.work,
      ),
    ];

    return items.map((item) => _buildCompletionItem(item, theme)).toList();
  }

  Widget _buildCompletionItem(CompletionItem item, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: item.isCompleted ? Colors.green : theme.colorScheme.onSurfaceVariant,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              item.title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: item.isCompleted
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant,
                decoration: null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOverview(ThemeData theme) {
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
            Text(
              'Aperçu du profil',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: null,
              ),
            ),
            const SizedBox(height: 16),
            _buildOverviewItem(
              'Membre depuis',
              _formatDate(createdAt),
              Icons.calendar_today,
              theme,
            ),
            _buildOverviewItem(
              'Dernière mise à jour',
              _formatDate(updatedAt),
              Icons.update,
              theme,
            ),
            _buildOverviewItem(
              'Statut d\'emploi',
              _getEmploymentStatusText(),
              Icons.work,
              theme,
            ),
            if (officeLocation?.isNotEmpty == true)
              _buildOverviewItem(
                'Bureau',
                officeLocation!,
                Icons.location_on,
                theme,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewItem(String label, String value, IconData icon, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getEducationSummary() {
    if (education.isEmpty) return 'Aucune formation';

    final degrees = education.map((e) => e.degree.toLowerCase());

    if (degrees.any((d) => d.contains('ph.d') || d.contains('doctorat'))) {
      return 'Niveau doctorat';
    } else if (degrees.any((d) => d.contains('master') || d.contains('m.s') || d.contains('m.a'))) {
      return 'Niveau master';
    } else if (degrees.any((d) => d.contains('bachelor') || d.contains('licence') || d.contains('b.s') || d.contains('b.a'))) {
      return 'Niveau licence';
    } else {
      return 'Formation certifiée';
    }
  }

  int _calculateYearsOfExperience() {
    if (experience.isEmpty) return 0;

    int totalMonths = 0;
    final now = DateTime.now();

    for (final exp in experience) {
      final endDate = exp.isCurrent ? now : (exp.endDate ?? now);
      final int months = (endDate.year - exp.startDate.year) * 12 +
                    (endDate.month - exp.startDate.month);
      totalMonths += months;
    }

    return (totalMonths ~/ 12);
  }

  Color _getCompletionColor() {
    final completion = completionPercentage;

    if (completion >= 80) {
      return Colors.green;
    } else if (completion >= 60) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  String _getEmploymentStatusText() {
    switch (employmentStatus) {
      case EmploymentStatus.fullTime:
        return 'Temps plein';
      case EmploymentStatus.partTime:
        return 'Temps partiel';
      case EmploymentStatus.contract:
        return 'Contractuel';
      case EmploymentStatus.visiting:
        return 'Professeur invité';
      case EmploymentStatus.emeritus:
        return 'Professeur émérite';
      case EmploymentStatus.sabbatical:
        return 'Sabbatique';
      case EmploymentStatus.retired:
        return 'Retraité';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class ProfileStat {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  const ProfileStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });
}

class CompletionItem {
  final String title;
  final bool isCompleted;
  final IconData icon;

  const CompletionItem(
    this.title,
    this.isCompleted,
    this.icon,
  );
}