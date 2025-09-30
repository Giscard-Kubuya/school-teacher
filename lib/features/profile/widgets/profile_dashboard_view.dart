import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';
import '../../../core/models/teacher.dart';
import '../../../core/services/profile_service.dart';
import 'profile_header.dart';
import 'profile_completion_card.dart';
import 'profile_section.dart';
import 'education_list.dart';
import 'experience_list.dart';
import 'contact_info_card.dart';
import 'specializations_chip_list.dart';
import 'profile_stats_grid.dart';
import '../screens/edit_profile_screen.dart';
import '../screens/privacy_settings_screen.dart';

class ProfileDashboardView extends StatefulWidget {
  final String teacherId;

  const ProfileDashboardView({
    super.key,
    required this.teacherId,
  });

  @override
  State<ProfileDashboardView> createState() => _ProfileDashboardViewState();
}

class _ProfileDashboardViewState extends State<ProfileDashboardView>
    with SingleTickerProviderStateMixin {
  TeacherWithProfile? _teacherWithProfile;
  bool _isLoading = true;
  bool _isRefreshing = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      debugPrint('Loading profile for teacher ID: ${widget.teacherId}');

      // Load actual profile from database
      final teacherWithProfile =
          await ProfileService.instance.getTeacherWithProfile(widget.teacherId);

      if (teacherWithProfile == null) {
        throw Exception('Teacher not found');
      }

      debugPrint(
          'Profile loaded successfully: ${teacherWithProfile.displayFullName}');

      if (mounted) {
        setState(() {
          _teacherWithProfile = teacherWithProfile;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement du profil: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refreshProfile() async {
    if (!mounted) return;

    setState(() => _isRefreshing = true);
    await _loadProfile();
    setState(() => _isRefreshing = false);
  }

  void _editProfile() {
    if (_teacherWithProfile == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: _teacherWithProfile!.profile!,
          onProfileUpdated: (updatedProfile) {
            setState(() {
              _teacherWithProfile =
                  _teacherWithProfile?.copyWithUpdatedProfile(updatedProfile);
            });
          },
        ),
      ),
    );
  }

  void _openPrivacySettings() {
    if (_teacherWithProfile?.profile == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PrivacySettingsScreen(
          profile: _teacherWithProfile!.profile!,
          onSettingsUpdated: (updatedProfile) {
            setState(() {
              _teacherWithProfile =
                  _teacherWithProfile?.copyWithUpdatedProfile(updatedProfile);
            });
          },
        ),
      ),
    );
  }

  void _shareProfile() {
    if (_teacherWithProfile?.profile == null) return;

    final profileText = '''
${_teacherWithProfile?.profile!.formalName}
${_teacherWithProfile?.profile!.specializations.map((s) => s.name).join(', ')}

${_teacherWithProfile?.profile!.personalStatement ?? ''}

Contact: ${_teacherWithProfile?.profile!.primaryEmail}
Office: ${_teacherWithProfile?.profile!.officeLocation ?? 'N/A'}
    ''';

    Clipboard.setData(ClipboardData(text: profileText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil copié dans le presse-papiers')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Chargement du profil...'),
            ],
          ),
        ),
      );
    }

    if (_teacherWithProfile?.profile == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person_outline,
                size: 64,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Profil non trouvé',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Impossible de charger les données du profil',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadProfile,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Header with actions
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Mon Profil',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: null,
                  ),
                ),
              ),
              if (_isRefreshing)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _refreshProfile,
                  tooltip: 'Actualiser',
                ),
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: _shareProfile,
                tooltip: 'Partager',
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _editProfile();
                      break;
                    case 'privacy':
                      _openPrivacySettings();
                      break;
                    case 'export':
                      _showExportDialog();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Modifier le profil'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'privacy',
                    child: ListTile(
                      leading: Icon(Icons.privacy_tip),
                      title: Text('Paramètres de confidentialité'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'export',
                    child: ListTile(
                      leading: Icon(Icons.download),
                      title: Text('Exporter le profil'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Profile content with tabs
        Expanded(
          child: Column(
            children: [
              // Profile header section
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ProfileHeader(
                        profile: _teacherWithProfile?.profile!,
                        showEditButton: false,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ProfileCompletionCard(
                          profile: _teacherWithProfile?.profile!),
                    ),
                  ],
                ),
              ),

              // Tab bar
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(icon: Icon(Icons.info_outline), text: 'À propos'),
                  Tab(icon: Icon(Icons.school_outlined), text: 'Éducation'),
                  Tab(icon: Icon(Icons.work_outline), text: 'Expérience'),
                  Tab(icon: Icon(Icons.bar_chart), text: 'Stats'),
                ],
              ),

              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAboutTab(),
                    _buildEducationTab(),
                    _buildExperienceTab(),
                    _buildStatsTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAboutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    if (_teacherWithProfile!
                            .profile!.personalStatement?.isNotEmpty ==
                        true)
                      ProfileSection(
                        title: 'Déclaration personnelle',
                        icon: Icons.person,
                        child: Text(
                          _teacherWithProfile!.profile!.personalStatement!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (_teacherWithProfile!
                        .profile!.specializations.isNotEmpty)
                      ProfileSection(
                        title: 'Spécialisations',
                        icon: Icons.stars,
                        child: SpecializationsChipList(
                          specializations:
                              _teacherWithProfile!.profile!.specializations,
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (_teacherWithProfile!
                        .profile!.teachingSubjects.isNotEmpty)
                      ProfileSection(
                        title: 'Matières enseignées',
                        icon: Icons.subject,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              _teacherWithProfile!.profile!.teachingSubjects
                                  .map((subject) => Chip(
                                        label: Text(subject),
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .primaryContainer
                                            .withValues(alpha: 0.5),
                                      ))
                                  .toList(),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    ContactInfoCard(teacherWithProfile: _teacherWithProfile),
                    const SizedBox(height: 16),
                    if (_teacherWithProfile!
                                .profile!.officeLocation?.isNotEmpty ==
                            true ||
                        _teacherWithProfile!.profile!.officeHours?.isNotEmpty ==
                            true)
                      ProfileSection(
                        title: 'Informations de bureau',
                        icon: Icons.location_on,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_teacherWithProfile!
                                    .profile!.officeLocation?.isNotEmpty ==
                                true)
                              _buildInfoRow(
                                  'Lieu',
                                  _teacherWithProfile!
                                      .profile!.officeLocation!),
                            if (_teacherWithProfile!
                                    .profile!.officeHours?.isNotEmpty ==
                                true) ...[
                              const SizedBox(height: 8),
                              _buildInfoRow('Heures de bureau',
                                  _teacherWithProfile!.profile!.officeHours!),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (_teacherWithProfile!.profile!.researchInterests?.isNotEmpty ==
              true) ...[
            const SizedBox(height: 16),
            ProfileSection(
              title: 'Intérêts de recherche',
              icon: Icons.science,
              child: Text(
                _teacherWithProfile!.profile!.researchInterests!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
          if (_teacherWithProfile!.profile!.awards.isNotEmpty) ...[
            const SizedBox(height: 16),
            ProfileSection(
              title: 'Récompenses et distinctions',
              icon: Icons.emoji_events,
              child: Column(
                children: _teacherWithProfile!.profile!.awards
                    .map((award) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.star, color: Colors.amber),
                          title: Text(award),
                        ))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEducationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: EducationList(
        education: _teacherWithProfile!.profile!.education ?? [],
        onEducationChanged: (updatedEducation) {
          setState(() {
            _teacherWithProfile = _teacherWithProfile?.copyWithUpdatedProfile(
                _teacherWithProfile!.profile!
                    .copyWith(education: updatedEducation));
          });
        },
      ),
    );
  }

  Widget _buildExperienceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ExperienceList(
        experience: _teacherWithProfile!.profile!.experience ?? [],
        onExperienceChanged: (updatedExperience) {
          setState(() {
            _teacherWithProfile = _teacherWithProfile?.copyWithUpdatedProfile(
                _teacherWithProfile!.profile!
                    .copyWith(experience: updatedExperience));
          });
        },
      ),
    );
  }

  Widget _buildStatsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProfileStatsGrid(teacherWithProfile: _teacherWithProfile),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: null,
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
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exporter le profil'),
        content:
            const Text('Choisissez le format d\'exportation de votre profil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _exportProfile('json');
            },
            child: const Text('JSON'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _exportProfile('pdf');
            },
            child: const Text('PDF'),
          ),
        ],
      ),
    );
  }

  void _exportProfile(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export $format bientôt disponible!')),
    );
  }
}
