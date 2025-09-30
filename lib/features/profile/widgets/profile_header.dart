import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';
import '../../../core/services/profile_service.dart';

class ProfileHeader extends StatefulWidget {
  final TeacherWithProfile? teacherWithProfile;
  final TeacherProfile? profile; // Keep for backward compatibility
  final bool showEditButton;
  final VoidCallback? onProfileUpdated;

  const ProfileHeader({
    super.key,
    this.teacherWithProfile,
    this.profile,
    this.showEditButton = true,
    this.onProfileUpdated,
  }) : assert(teacherWithProfile != null || profile != null, 'Either teacherWithProfile or profile must be provided');

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  final bool _isUpdatingImage = false;

  // Helper getters to access data from either source
  String get displayName {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.displayFullName;
    }
    return widget.profile!.displayName ?? widget.profile!.fullName;
  }

  String? get profileImageUrl {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.bestProfileImageUrl;
    }
    return widget.profile!.profileImageUrl;
  }

  String get initials {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.initials;
    }
    return widget.profile!.initials;
  }

  String get primaryEmail {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.primaryEmail;
    }
    return widget.profile!.primaryEmail;
  }

  String get primaryPhone {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.primaryPhone;
    }
    return widget.profile!.primaryPhone;
  }

  TeacherTitle? get title {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.title;
    }
    return widget.profile!.title;
  }

  EmploymentStatus get employmentStatus {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.employmentStatus;
    }
    return widget.profile!.employmentStatus;
  }

  List<Education> get education {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.education;
    }
    return widget.profile!.education;
  }

  List<Experience> get experience {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.experience;
    }
    return widget.profile!.experience;
  }

  List<String> get teachingSubjects {
    if (widget.teacherWithProfile != null) {
      return widget.teacherWithProfile!.teachingSubjects;
    }
    return widget.profile!.teachingSubjects;
  }

  Future<void> _changeProfileImage() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité de changement d\'image bientôt disponible')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Profile Image
          Stack(
            children: [
              _buildProfileImage(),
              if (widget.showEditButton)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: _buildEditImageButton(theme),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Name and Title
          Column(
            children: [
              Text(
                displayName,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              if (title != null ||
                  employmentStatus != EmploymentStatus.fullTime)
                const SizedBox(height: 4),

              if (title != null)
                Text(
                  _getTitleText(title!),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),

              if (employmentStatus != EmploymentStatus.fullTime)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(employmentStatus)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getStatusText(employmentStatus),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _getStatusColor(employmentStatus),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Contact Info
          if (primaryEmail.isNotEmpty ||
              primaryPhone.isNotEmpty)
            _buildContactInfo(theme),

          const SizedBox(height: 16),

          // Quick Stats
          if (!isSmallScreen) _buildQuickStats(theme),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    final theme = Theme.of(context);
    const size = 120.0;

    Widget imageWidget;

    if (_isUpdatingImage) {
      imageWidget = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.colorScheme.outline,
            width: 2,
          ),
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    } else if (profileImageUrl?.isNotEmpty == true) {
      final imagePath = profileImageUrl!;

      if (imagePath.startsWith('http')) {
        imageWidget = CircleAvatar(
          radius: size / 2,
          backgroundImage: NetworkImage(imagePath),
          onBackgroundImageError: (error, stackTrace) {
            debugPrint('Error loading profile image: $error');
          },
        );
      } else if (File(imagePath).existsSync()) {
        imageWidget = CircleAvatar(
          radius: size / 2,
          backgroundImage: FileImage(File(imagePath)),
        );
      } else {
        imageWidget = _buildDefaultAvatar(size, theme);
      }
    } else {
      imageWidget = _buildDefaultAvatar(size, theme);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _buildDefaultAvatar(double size, ThemeData theme) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildEditImageButton(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: _isUpdatingImage ? null : _changeProfileImage,
        icon: Icon(
          Icons.camera_alt,
          color: theme.colorScheme.onPrimary,
          size: 20,
        ),
        constraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 36,
        ),
        padding: const EdgeInsets.all(8),
      ),
    );
  }

  Widget _buildContactInfo(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          if (primaryEmail.isNotEmpty)
            _buildContactItem(
              Icons.email_outlined,
              primaryEmail,
              theme,
            ),

          if (primaryEmail.isNotEmpty &&
              primaryPhone.isNotEmpty)
            const SizedBox(height: 8),

          if (primaryPhone.isNotEmpty)
            _buildContactItem(
              Icons.phone_outlined,
              primaryPhone,
              theme,
            ),
        ],
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String text, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStats(ThemeData theme) {
    final stats = [
      {
        'label': 'Éducation',
        'value': '${education.length}',
        'icon': Icons.school_outlined,
      },
      {
        'label': 'Expérience',
        'value': '${experience.length}',
        'icon': Icons.work_outline,
      },
      {
        'label': 'Matières',
        'value': '${teachingSubjects.length}',
        'icon': Icons.subject_outlined,
      },
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: stats.map((stat) => _buildStatItem(stat, theme)).toList(),
    );
  }

  Widget _buildStatItem(Map<String, dynamic> stat, ThemeData theme) {
    return Column(
      children: [
        Icon(
          stat['icon'] as IconData,
          color: theme.colorScheme.primary,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          stat['value'] as String,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          stat['label'] as String,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _getTitleText(TeacherTitle title) {
    switch (title) {
      case TeacherTitle.mr:
        return 'Monsieur';
      case TeacherTitle.mrs:
        return 'Madame';
      case TeacherTitle.ms:
        return 'Mademoiselle';
      case TeacherTitle.dr:
        return 'Docteur';
      case TeacherTitle.prof:
        return 'Professeur';
      case TeacherTitle.assistant:
        return 'Professeur Assistant';
      case TeacherTitle.associate:
        return 'Professeur Associé';
      case TeacherTitle.lecturer:
        return 'Maître de Conférences';
      case TeacherTitle.instructor:
        return 'Instructeur';
    }
  }

  String _getStatusText(EmploymentStatus status) {
    switch (status) {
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

  Color _getStatusColor(EmploymentStatus status) {
    switch (status) {
      case EmploymentStatus.fullTime:
        return Colors.green;
      case EmploymentStatus.partTime:
        return Colors.blue;
      case EmploymentStatus.contract:
        return Colors.orange;
      case EmploymentStatus.visiting:
        return Colors.purple;
      case EmploymentStatus.emeritus:
        return Colors.amber;
      case EmploymentStatus.sabbatical:
        return Colors.teal;
      case EmploymentStatus.retired:
        return Colors.grey;
    }
  }
}