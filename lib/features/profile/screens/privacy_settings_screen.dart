import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/services/profile_service.dart';

class PrivacySettingsScreen extends StatefulWidget {
  final TeacherProfile profile;
  final ValueChanged<TeacherProfile> onSettingsUpdated;

  const PrivacySettingsScreen({
    super.key,
    required this.profile,
    required this.onSettingsUpdated,
  });

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _isSaving = false;

  late bool _isPublic;
  late bool _allowStudentContact;
  late bool _showContactInfo;
  late bool _showPersonalInfo;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    _isPublic = widget.profile.isPublic;
    _allowStudentContact = widget.profile.allowStudentContact;
    _showContactInfo = widget.profile.showContactInfo;
    _showPersonalInfo = widget.profile.showPersonalInfo;
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);

    try {
      final success = await ProfileService.instance.updatePrivacySettings(
        widget.profile.teacherId,
        isPublic: _isPublic,
        allowStudentContact: _allowStudentContact,
        showContactInfo: _showContactInfo,
        showPersonalInfo: _showPersonalInfo,
      );

      if (success && mounted) {
        final updatedProfile = widget.profile.copyWith(
          isPublic: _isPublic,
          allowStudentContact: _allowStudentContact,
          showContactInfo: _showContactInfo,
          showPersonalInfo: _showPersonalInfo,
          updatedAt: DateTime.now(),
        );

        widget.onSettingsUpdated(updatedProfile);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paramètres mis à jour avec succès')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la mise à jour'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres de confidentialité'),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveSettings,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sauvegarder'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Visibilité du profil'),
            const SizedBox(height: 16),
            _buildPrivacyCard(
              title: 'Profil public',
              description: 'Votre profil est visible par tous les utilisateurs de la plateforme',
              value: _isPublic,
              onChanged: (value) => setState(() => _isPublic = value),
              icon: Icons.public,
              color: Colors.green,
            ),
            const SizedBox(height: 24),

            _buildSectionHeader('Contact'),
            const SizedBox(height: 16),
            _buildPrivacyCard(
              title: 'Permettre le contact étudiant',
              description: 'Les étudiants peuvent vous contacter via la plateforme',
              value: _allowStudentContact,
              onChanged: (value) => setState(() => _allowStudentContact = value),
              icon: Icons.contact_page,
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            _buildPrivacyCard(
              title: 'Afficher les informations de contact',
              description: 'Email et téléphone visibles sur votre profil public',
              value: _showContactInfo,
              onChanged: (value) => setState(() => _showContactInfo = value),
              icon: Icons.contact_mail,
              color: Colors.orange,
            ),
            const SizedBox(height: 24),

            _buildSectionHeader('Informations personnelles'),
            const SizedBox(height: 16),
            _buildPrivacyCard(
              title: 'Afficher les informations personnelles',
              description: 'Date de naissance, nationalité et autres détails personnels',
              value: _showPersonalInfo,
              onChanged: (value) => setState(() => _showPersonalInfo = value),
              icon: Icons.person,
              color: Colors.purple,
            ),
            const SizedBox(height: 32),

            _buildPrivacyTips(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
    );
  }

  Widget _buildPrivacyCard({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);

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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeColor: color,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyTips(ThemeData theme) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Conseils de confidentialité',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTipItem(
              '🔒 Profil privé',
              'Un profil privé n\'est visible que par vous et les administrateurs',
              theme,
            ),
            _buildTipItem(
              '📧 Contact sélectif',
              'Vous pouvez désactiver le contact étudiant tout en gardant votre profil public',
              theme,
            ),
            _buildTipItem(
              '👁️ Contrôle des informations',
              'Choisissez soigneusement quelles informations personnelles partager',
              theme,
            ),
            _buildTipItem(
              '⚡ Modifications instantanées',
              'Tous les changements prennent effet immédiatement après sauvegarde',
              theme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipItem(String title, String description, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 8, right: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}