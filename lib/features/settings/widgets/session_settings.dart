import 'package:flutter/material.dart';

class SessionSettingsScreen extends StatefulWidget {
  final String userId;

  const SessionSettingsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<SessionSettingsScreen> createState() => _SessionSettingsScreenState();
}

class _SessionSettingsScreenState extends State<SessionSettingsScreen> {
  List<ActiveSession> _activeSessions = [];
  bool _isLoading = true;
  bool _autoLogoutEnabled = true;
  int _autoLogoutMinutes = 30;
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _loadSessionData();
  }

  Future<void> _loadSessionData() async {
    setState(() {
      _isLoading = true;
    });

    // TODO: Load from session service
    await Future.delayed(const Duration(seconds: 1));

    setState(() {
      _activeSessions = [
        ActiveSession(
          id: '1',
          deviceName: 'MacBook Pro',
          platform: 'macOS',
          browser: 'Safari',
          location: 'New York, USA',
          lastActive: DateTime.now().subtract(const Duration(minutes: 5)),
          isCurrent: true,
          ipAddress: '192.168.1.100',
        ),
        ActiveSession(
          id: '2',
          deviceName: 'iPhone 13',
          platform: 'iOS',
          browser: 'Safari Mobile',
          location: 'New York, USA',
          lastActive: DateTime.now().subtract(const Duration(hours: 2)),
          isCurrent: false,
          ipAddress: '192.168.1.101',
        ),
        ActiveSession(
          id: '3',
          deviceName: 'Windows PC',
          platform: 'Windows',
          browser: 'Chrome',
          location: 'Boston, USA',
          lastActive: DateTime.now().subtract(const Duration(days: 1)),
          isCurrent: false,
          ipAddress: '203.0.113.45',
        ),
      ];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessionData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Session Settings
                _buildSettingsSection(),
                const SizedBox(height: 24),

                // Active Sessions
                _buildActiveSessionsSection(),
                const SizedBox(height: 24),

                // Security Actions
                _buildSecurityActionsSection(),
              ],
            ),
    );
  }

  Widget _buildSettingsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Settings',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),

            // Auto Logout
            SwitchListTile(
              title: const Text('Auto Logout'),
              subtitle: Text(
                _autoLogoutEnabled
                    ? 'Automatically log out after $_autoLogoutMinutes minutes of inactivity'
                    : 'Stay logged in until manually signed out',
              ),
              value: _autoLogoutEnabled,
              onChanged: (value) {
                setState(() {
                  _autoLogoutEnabled = value;
                });
              },
            ),

            if (_autoLogoutEnabled) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto logout after: $_autoLogoutMinutes minutes',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Slider(
                      value: _autoLogoutMinutes.toDouble(),
                      min: 5,
                      max: 120,
                      divisions: 23,
                      label: '$_autoLogoutMinutes min',
                      onChanged: (value) {
                        setState(() {
                          _autoLogoutMinutes = value.round();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],

            const Divider(),

            // Remember Me
            SwitchListTile(
              title: const Text('Remember Me'),
              subtitle: const Text('Stay signed in on this device'),
              value: _rememberMe,
              onChanged: (value) {
                setState(() {
                  _rememberMe = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSessionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Active Sessions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Text(
                  '${_activeSessions.length} active',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._activeSessions.map((session) => _buildSessionTile(session)),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionTile(ActiveSession session) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: session.isCurrent
            ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
            : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: session.isCurrent
            ? Border.all(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              )
            : null,
      ),
      child: Row(
        children: [
          // Device Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getDeviceIcon(session.platform),
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Session Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      session.deviceName,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (session.isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Current',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${session.platform} • ${session.browser}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
                Text(
                  '${session.location} • ${_formatLastActive(session.lastActive)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
                Text(
                  session.ipAddress,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // Actions
          if (!session.isCurrent)
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.red),
              onPressed: () => _terminateSession(session),
            ),
        ],
      ),
    );
  }

  Widget _buildSecurityActionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Security Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),

            // Terminate All Other Sessions
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.logout,
                  color: Colors.red,
                  size: 20,
                ),
              ),
              title: const Text('Sign out all other devices'),
              subtitle: const Text('End all sessions except this one'),
              onTap: _terminateAllOtherSessions,
            ),

            const Divider(),

            // View Login History
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.history,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  size: 20,
                ),
              ),
              title: const Text('Login History'),
              subtitle: const Text('View your recent login activity'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _viewLoginHistory,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDeviceIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'ios':
        return Icons.phone_iphone;
      case 'android':
        return Icons.phone_android;
      case 'macos':
        return Icons.laptop_mac;
      case 'windows':
        return Icons.laptop_windows;
      case 'linux':
        return Icons.laptop;
      default:
        return Icons.devices;
    }
  }

  String _formatLastActive(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 30) {
      return '${difference.inDays}d ago';
    } else {
      return '${(difference.inDays / 30).floor()}mo ago';
    }
  }

  void _terminateSession(ActiveSession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Session'),
        content: Text(
          'Are you sure you want to end the session on ${session.deviceName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performTerminateSession(session);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('End Session'),
          ),
        ],
      ),
    );
  }

  void _performTerminateSession(ActiveSession session) {
    setState(() {
      _activeSessions.removeWhere((s) => s.id == session.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Session on ${session.deviceName} ended'),
      ),
    );
  }

  void _terminateAllOtherSessions() {
    final otherSessionsCount = _activeSessions.where((s) => !s.isCurrent).length;

    if (otherSessionsCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other active sessions')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End All Other Sessions'),
        content: Text(
          'Are you sure you want to end all $otherSessionsCount other active sessions? This will sign you out on all other devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performTerminateAllOtherSessions();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('End All'),
          ),
        ],
      ),
    );
  }

  void _performTerminateAllOtherSessions() {
    setState(() {
      _activeSessions.removeWhere((session) => !session.isCurrent);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All other sessions ended')),
    );
  }

  void _viewLoginHistory() {
    // TODO: Navigate to login history screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Login history coming soon')),
    );
  }
}

class ActiveSession {
  final String id;
  final String deviceName;
  final String platform;
  final String browser;
  final String location;
  final DateTime lastActive;
  final bool isCurrent;
  final String ipAddress;

  ActiveSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.browser,
    required this.location,
    required this.lastActive,
    required this.isCurrent,
    required this.ipAddress,
  });
}