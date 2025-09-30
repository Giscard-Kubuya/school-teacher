import 'package:flutter/material.dart';

class PrivacySettingsScreen extends StatefulWidget {
  final String userId;

  const PrivacySettingsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _profileVisibility = true;
  bool _onlineStatus = true;
  bool _lastSeen = false;
  bool _readReceipts = true;
  bool _typingIndicators = true;
  bool _dataCollection = false;
  bool _crashReporting = true;
  bool _analytics = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildVisibilitySection(),
          const SizedBox(height: 24),
          _buildMessagingSection(),
          const SizedBox(height: 24),
          _buildDataSection(),
        ],
      ),
    );
  }

  Widget _buildVisibilitySection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile Visibility',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Profile Visibility'),
              subtitle: const Text('Allow others to see your profile'),
              value: _profileVisibility,
              onChanged: (value) => setState(() => _profileVisibility = value),
            ),
            SwitchListTile(
              title: const Text('Online Status'),
              subtitle: const Text('Show when you are online'),
              value: _onlineStatus,
              onChanged: (value) => setState(() => _onlineStatus = value),
            ),
            SwitchListTile(
              title: const Text('Last Seen'),
              subtitle: const Text('Show when you were last active'),
              value: _lastSeen,
              onChanged: (value) => setState(() => _lastSeen = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagingSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Messaging Privacy',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Read Receipts'),
              subtitle: const Text('Show when you read messages'),
              value: _readReceipts,
              onChanged: (value) => setState(() => _readReceipts = value),
            ),
            SwitchListTile(
              title: const Text('Typing Indicators'),
              subtitle: const Text('Show when you are typing'),
              value: _typingIndicators,
              onChanged: (value) => setState(() => _typingIndicators = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data & Analytics',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Data Collection'),
              subtitle: const Text('Allow collection of usage data'),
              value: _dataCollection,
              onChanged: (value) => setState(() => _dataCollection = value),
            ),
            SwitchListTile(
              title: const Text('Crash Reporting'),
              subtitle: const Text('Send crash reports to improve the app'),
              value: _crashReporting,
              onChanged: (value) => setState(() => _crashReporting = value),
            ),
            SwitchListTile(
              title: const Text('Analytics'),
              subtitle: const Text('Allow anonymous usage analytics'),
              value: _analytics,
              onChanged: (value) => setState(() => _analytics = value),
            ),
          ],
        ),
      ),
    );
  }
}