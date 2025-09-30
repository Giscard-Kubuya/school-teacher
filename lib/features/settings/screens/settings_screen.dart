import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../widgets/settings_section.dart';
import '../widgets/theme_selector.dart';
import '../widgets/session_settings.dart';
import '../widgets/notification_settings.dart';
import '../widgets/privacy_settings.dart';
import '../widgets/account_settings.dart';
import '../widgets/app_info.dart';

class SettingsScreen extends StatefulWidget {
  final String userId;

  const SettingsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
        elevation: 0,
      ),
      body: isLargeScreen ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Settings sidebar
        Container(
          width: 280,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              right: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
            ),
          ),
          child: _buildSettingsList(),
        ),
        // Settings content
        Expanded(
          child: _buildSettingsContent(),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return _buildSettingsList();
  }

  Widget _buildSettingsList() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        // User Profile Section
        _buildUserProfile(),
        const SizedBox(height: 24),

        // App Settings
        SettingsSection(
          title: 'App Settings',
          children: [
            _buildSettingsTile(
              icon: Icons.palette,
              title: 'Theme & Appearance',
              subtitle: 'Customize your app appearance',
              onTap: () => _navigateToThemeSettings(),
            ),
            _buildSettingsTile(
              icon: Icons.access_time,
              title: 'Session Management',
              subtitle: 'Manage your login sessions',
              onTap: () => _navigateToSessionSettings(),
            ),
            _buildSettingsTile(
              icon: Icons.language,
              title: 'Language & Region',
              subtitle: 'Change app language and region',
              onTap: () => _navigateToLanguageSettings(),
            ),
          ],
        ),

        // Notifications
        SettingsSection(
          title: 'Notifications',
          children: [
            _buildSettingsTile(
              icon: Icons.notifications,
              title: 'Push Notifications',
              subtitle: 'Manage notification preferences',
              onTap: () => _navigateToNotificationSettings(),
            ),
            _buildSettingsTile(
              icon: Icons.email,
              title: 'Email Notifications',
              subtitle: 'Configure email alerts',
              onTap: () => _navigateToEmailSettings(),
            ),
          ],
        ),

        // Privacy & Security
        SettingsSection(
          title: 'Privacy & Security',
          children: [
            _buildSettingsTile(
              icon: Icons.security,
              title: 'Privacy Settings',
              subtitle: 'Control your privacy preferences',
              onTap: () => _navigateToPrivacySettings(),
            ),
            _buildSettingsTile(
              icon: Icons.lock,
              title: 'Security',
              subtitle: 'Password and security settings',
              onTap: () => _navigateToSecuritySettings(),
            ),
            _buildSettingsTile(
              icon: Icons.backup,
              title: 'Data & Backup',
              subtitle: 'Manage your data and backups',
              onTap: () => _navigateToDataSettings(),
            ),
          ],
        ),


        // Account
        SettingsSection(
          title: 'Account',
          children: [
            _buildSettingsTile(
              icon: Icons.person,
              title: 'Account Settings',
              subtitle: 'Manage your account information',
              onTap: () => _navigateToAccountSettings(),
            ),
            _buildSettingsTile(
              icon: Icons.school,
              title: 'Institution Settings',
              subtitle: 'Configure institution preferences',
              onTap: () => _navigateToInstitutionSettings(),
            ),
          ],
        ),

        // Support & About
        SettingsSection(
          title: 'Support & About',
          children: [
            _buildSettingsTile(
              icon: Icons.help,
              title: 'Help & Support',
              subtitle: 'Get help and contact support',
              onTap: () => _navigateToHelpSettings(),
            ),
            _buildSettingsTile(
              icon: Icons.info,
              title: 'About',
              subtitle: 'App version and information',
              onTap: () => _navigateToAppInfo(),
            ),
            _buildSettingsTile(
              icon: Icons.rate_review,
              title: 'Rate App',
              subtitle: 'Rate and review the app',
              onTap: () => _rateApp(),
            ),
          ],
        ),

        // Logout
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ElevatedButton.icon(
            onPressed: _showLogoutDialog,
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.withValues(alpha: 0.1),
              foregroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildSettingsContent() {
    // This would show detailed settings content in desktop mode
    return Container(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.settings,
              size: 64,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Select a setting from the sidebar',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.grey.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfile() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Icon(
              Icons.person,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'John Doe', // TODO: Get from user service
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Teacher', // TODO: Get from user service
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'john.doe@school.edu',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _navigateToProfileEdit(),
            icon: const Icon(Icons.edit, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          size: 20,
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  // Navigation methods
  void _navigateToThemeSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ThemeSelectorScreen(),
      ),
    );
  }

  void _navigateToSessionSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionSettingsScreen(userId: widget.userId),
      ),
    );
  }

  void _navigateToLanguageSettings() {
    // TODO: Implement language settings
    _showComingSoon('Language & Region Settings');
  }

  void _navigateToNotificationSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NotificationSettingsScreen(userId: widget.userId),
      ),
    );
  }

  void _navigateToEmailSettings() {
    // TODO: Implement email settings
    _showComingSoon('Email Notification Settings');
  }

  void _navigateToPrivacySettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PrivacySettingsScreen(userId: widget.userId),
      ),
    );
  }

  void _navigateToSecuritySettings() {
    // TODO: Implement security settings
    _showComingSoon('Security Settings');
  }

  void _navigateToDataSettings() {
    // TODO: Implement data settings
    _showComingSoon('Data & Backup Settings');
  }

  void _navigateToAccountSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AccountSettingsScreen(userId: widget.userId),
      ),
    );
  }

  void _navigateToInstitutionSettings() {
    // TODO: Implement institution settings
    _showComingSoon('Institution Settings');
  }

  void _navigateToHelpSettings() {
    // TODO: Implement help settings
    _showComingSoon('Help & Support');
  }

  void _navigateToAppInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AppInfoScreen(),
      ),
    );
  }

  void _navigateToProfileEdit() {
    // TODO: Navigate to profile edit screen
    _showComingSoon('Profile Edit');
  }

  void _rateApp() {
    // TODO: Implement app rating
    _showComingSoon('App Rating');
  }

  void _showComingSoon(String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Coming Soon'),
        content: Text('$feature will be available in a future update.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performLogout();
            },
            child: const Text('Sign Out'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
    );
  }

  void _performLogout() {
    // TODO: Implement logout logic
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login',
      (route) => false,
    );
  }

}