import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppInfoScreen extends StatelessWidget {
  const AppInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App Icon and Name
          _buildAppHeader(),
          const SizedBox(height: 32),

          // Version Information
          _buildVersionInfo(),
          const SizedBox(height: 24),

          // App Description
          _buildAppDescription(),
          const SizedBox(height: 24),

          // Features
          _buildFeatures(),
          const SizedBox(height: 24),

          // Legal Information
          _buildLegalInfo(),
          const SizedBox(height: 24),

          // Developer Information
          _buildDeveloperInfo(),
          const SizedBox(height: 24),

          // Build Information
          _buildBuildInfo(),
        ],
      ),
    );
  }

  Widget _buildAppHeader() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.school,
                size: 40,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'School Teacher App',
              style: TextStyle(
                fontSize: 24,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Empowering educators with modern tools',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVersionInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Version Information',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Version', '1.0.0'),
            _buildInfoRow('Build', '1 (2024.03.15)'),
            _buildInfoRow('Platform', 'Flutter 3.19.0'),
            _buildInfoRow('Dart', '3.3.0'),
          ],
        ),
      ),
    );
  }

  Widget _buildAppDescription() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'About This App',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'School Teacher App is a comprehensive platform designed to help educators manage their classroom activities, communicate with students, track progress, and streamline administrative tasks. Built with modern technology and user-friendly design, it empowers teachers to focus on what matters most - teaching.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.withValues(alpha: 0.8),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatures() {
    final features = [
      {
        'icon': Icons.dashboard,
        'title': 'Dashboard',
        'description': 'Comprehensive overview of all activities'
      },
      {
        'icon': Icons.people,
        'title': 'Student Management',
        'description': 'Manage student profiles and track progress'
      },
      {
        'icon': Icons.school,
        'title': 'Course Management',
        'description': 'Organize courses and curriculum'
      },
      {
        'icon': Icons.message,
        'title': 'Real-time Messaging',
        'description': 'Communicate with students and colleagues'
      },
      {
        'icon': Icons.analytics,
        'title': 'Analytics',
        'description': 'Detailed insights and performance metrics'
      },
      {
        'icon': Icons.settings,
        'title': 'Customization',
        'description': 'Personalize your experience'
      },
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Features',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            ...features.map((feature) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      feature['icon'] as IconData,
                      color: const Color(0xFF2E7D32),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature['title'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          feature['description'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Legal',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            _buildLegalTile(
              title: 'Privacy Policy',
              subtitle: 'How we handle your data',
              onTap: () {
                // TODO: Show privacy policy
              },
            ),
            _buildLegalTile(
              title: 'Terms of Service',
              subtitle: 'Terms and conditions of use',
              onTap: () {
                // TODO: Show terms of service
              },
            ),
            _buildLegalTile(
              title: 'Open Source Licenses',
              subtitle: 'Third-party libraries and licenses',
              onTap: () {
                // TODO: Show licenses
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalTile({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildDeveloperInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Developer',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Developer', 'Education Tech Solutions'),
            _buildInfoRow('Website', 'www.edtechsolutions.com'),
            _buildInfoRow('Support', 'support@edtechsolutions.com'),
            _buildInfoRow('Phone', '+1 (555) 123-4567'),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildSocialButton(
                  icon: Icons.language,
                  label: 'Website',
                  onPressed: () {
                    // TODO: Open website
                  },
                ),
                const SizedBox(width: 8),
                _buildSocialButton(
                  icon: Icons.email,
                  label: 'Support',
                  onPressed: () {
                    // TODO: Open email
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }

  Widget _buildBuildInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Build Information',
              style: TextStyle(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Build Date', '2024-03-15 10:30:00 UTC'),
            _buildInfoRow('Git Commit', 'a1b2c3d4'),
            _buildInfoRow('Environment', 'Production'),
            _buildInfoRow('Target SDK', 'Android 34, iOS 17'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _copyBuildInfo();
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy Build Info'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.withValues(alpha: 0.7),
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _copyBuildInfo() {
    final buildInfo = '''
School Teacher App - Build Information
Version: 1.0.0
Build: 1 (2024.03.15)
Platform: Flutter 3.19.0
Dart: 3.3.0
Build Date: 2024-03-15 10:30:00 UTC
Git Commit: a1b2c3d4
Environment: Production
Target SDK: Android 34, iOS 17
''';

    Clipboard.setData(ClipboardData(text: buildInfo));
  }
}