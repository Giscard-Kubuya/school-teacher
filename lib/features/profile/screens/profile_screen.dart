import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';
import '../../../core/services/profile_service.dart';
import '../../../core/services/database_service.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_completion_card.dart';
import '../widgets/profile_section.dart';
import '../widgets/education_list.dart';
import '../widgets/experience_list.dart';
import '../widgets/contact_info_card.dart';
import '../widgets/specializations_chip_list.dart';
import '../widgets/profile_stats_grid.dart';
import 'edit_profile_screen.dart';
import 'privacy_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String teacherId;

  const ProfileScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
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
      // Use the new TeacherWithProfile method
      var teacherWithProfile = await ProfileService.instance.getTeacherWithProfile(widget.teacherId);

      if (teacherWithProfile == null) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enseignant non trouvé'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // If teacher exists but no profile, create default profile
      if (teacherWithProfile.profile == null) {
        await ProfileService.instance.createDefaultProfile(
          widget.teacherId,
          teacherWithProfile.fullName,
          teacherWithProfile.email ?? '',
        );

        // Refresh with the new profile
        teacherWithProfile = await ProfileService.instance.getTeacherWithProfile(widget.teacherId);
      }

      if (mounted) {
        setState(() {
          _teacherWithProfile = teacherWithProfile;
          _isLoading = false;
        });
      }
    } catch (e) {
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
    if (_teacherWithProfile?.profile == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: _teacherWithProfile!.profile!,
          onProfileUpdated: (updatedProfile) {
            setState(() {
              _teacherWithProfile = _teacherWithProfile!.copyWithUpdatedProfile(updatedProfile);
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
              _teacherWithProfile = _teacherWithProfile!.copyWithUpdatedProfile(updatedProfile);
            });
          },
        ),
      ),
    );
  }

  void _shareProfile() {
    if (_teacherWithProfile == null) return;

    final profileText = '''
${_teacherWithProfile!.formalName}
${_teacherWithProfile!.specializations.map((s) => s.name).join(', ')}

${_teacherWithProfile!.personalStatement ?? ''}

Contact: ${_teacherWithProfile!.primaryEmail}
Office: ${_teacherWithProfile!.officeLocation ?? 'N/A'}
    ''';

    Clipboard.setData(ClipboardData(text: profileText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil copié dans le presse-papiers')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profil'),
          elevation: 0,
        ),
        body: const Center(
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

    if (_teacherWithProfile == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profil'),
          elevation: 0,
        ),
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

    return Scaffold(
      body: isLargeScreen ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        _buildSliverAppBar(),
      ],
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left sidebar with profile info
          SizedBox(
            width: 350,
            child: Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    ProfileHeader(
                      teacherWithProfile: _teacherWithProfile!,
                      showEditButton: false,
                    ),
                    const SizedBox(height: 24),
                    ProfileCompletionCard(teacherWithProfile: _teacherWithProfile!),
                    const SizedBox(height: 24),
                    ContactInfoCard(teacherWithProfile: _teacherWithProfile!),
                    const SizedBox(height: 24),
                    _buildQuickActions(),
                  ],
                ),
              ),
            ),
          ),
          // Main content area
          Expanded(
            child: _buildTabContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        _buildSliverAppBar(),
        SliverToBoxAdapter(
          child: Column(
            children: [
              ProfileHeader(teacherWithProfile: _teacherWithProfile!),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ProfileCompletionCard(teacherWithProfile: _teacherWithProfile!),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _SliverTabBarDelegate(
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.info_outline), text: 'À propos'),
                Tab(icon: Icon(Icons.school_outlined), text: 'Éducation'),
                Tab(icon: Icon(Icons.work_outline), text: 'Expérience'),
                Tab(icon: Icon(Icons.bar_chart), text: 'Stats'),
              ],
            ),
          ),
        ),
      ],
      body: _buildTabContent(),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(_teacherWithProfile!.displayFullName),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (_isRefreshing)
          const Padding(
            padding: EdgeInsets.all(16),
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
    );
  }

  Widget _buildTabContent() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildAboutTab(),
        _buildEducationTab(),
        _buildExperienceTab(),
        _buildStatsTab(),
      ],
    );
  }

  Widget _buildAboutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_teacherWithProfile!.personalStatement?.isNotEmpty == true)
            ProfileSection(
              title: 'Déclaration personnelle',
              icon: Icons.person,
              child: Text(
                _teacherWithProfile!.personalStatement!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          const SizedBox(height: 24),
          if (_teacherWithProfile!.specializations.isNotEmpty)
            ProfileSection(
              title: 'Spécialisations',
              icon: Icons.stars,
              child: SpecializationsChipList(
                specializations: _teacherWithProfile!.specializations,
              ),
            ),
          const SizedBox(height: 24),
          if (_teacherWithProfile!.teachingSubjects.isNotEmpty)
            ProfileSection(
              title: 'Matières enseignées',
              icon: Icons.subject,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _teacherWithProfile!.teachingSubjects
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
          const SizedBox(height: 24),
          if (_teacherWithProfile!.researchInterests?.isNotEmpty == true)
            ProfileSection(
              title: 'Intérêts de recherche',
              icon: Icons.science,
              child: Text(
                _teacherWithProfile!.researchInterests!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          const SizedBox(height: 24),
          if (_teacherWithProfile!.officeLocation?.isNotEmpty == true ||
              _teacherWithProfile!.officeHours?.isNotEmpty == true)
            ProfileSection(
              title: 'Informations de bureau',
              icon: Icons.location_on,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_teacherWithProfile!.officeLocation?.isNotEmpty == true)
                    _buildInfoRow('Lieu', _teacherWithProfile!.officeLocation!),
                  if (_teacherWithProfile!.officeHours?.isNotEmpty == true) ...[
                    const SizedBox(height: 8),
                    _buildInfoRow('Heures de bureau', _teacherWithProfile!.officeHours!),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
          if (_teacherWithProfile!.awards.isNotEmpty)
            ProfileSection(
              title: 'Récompenses et distinctions',
              icon: Icons.emoji_events,
              child: Column(
                children: _teacherWithProfile!.awards
                    .map((award) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.star, color: Colors.amber),
                          title: Text(award),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEducationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: EducationList(
        education: _teacherWithProfile!.education,
        onEducationChanged: (updatedEducation) {
          setState(() {
            _teacherWithProfile = _teacherWithProfile!.copyWithUpdatedProfile(
              _teacherWithProfile!.profile!.copyWith(education: updatedEducation),
            );
          });
        },
      ),
    );
  }

  Widget _buildExperienceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ExperienceList(
        experience: _teacherWithProfile!.experience,
        onExperienceChanged: (updatedExperience) {
          setState(() {
            _teacherWithProfile = _teacherWithProfile!.copyWithUpdatedProfile(
              _teacherWithProfile!.profile!.copyWith(experience: updatedExperience),
            );
          });
        },
      ),
    );
  }

  Widget _buildStatsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProfileStatsGrid(teacherWithProfile: _teacherWithProfile!),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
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

  Widget _buildQuickActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit),
            label: const Text('Modifier le profil'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openPrivacySettings,
            icon: const Icon(Icons.privacy_tip),
            label: const Text('Confidentialité'),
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
        content: const Text(
            'Choisissez le format d\'exportation de votre profil.'),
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

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverTabBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}