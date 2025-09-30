import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  final String userId;

  const NotificationSettingsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  // Push notification settings
  bool _pushNotificationsEnabled = true;
  bool _messageNotifications = true;
  bool _gradeNotifications = true;
  bool _assignmentNotifications = true;
  bool _announcementNotifications = true;
  bool _reminderNotifications = true;

  // Email notification settings
  bool _emailNotificationsEnabled = false;
  bool _dailyDigest = true;
  bool _weeklyReport = true;

  // Sound and vibration
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  String _notificationSound = 'Default';

  // Quiet hours
  bool _quietHoursEnabled = false;
  TimeOfDay _quietStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _quietEnd = const TimeOfDay(hour: 7, minute: 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPushNotificationSection(),
          const SizedBox(height: 24),
          _buildEmailNotificationSection(),
          const SizedBox(height: 24),
          _buildSoundVibrationSection(),
          const SizedBox(height: 24),
          _buildQuietHoursSection(),
        ],
      ),
    );
  }

  Widget _buildPushNotificationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Push Notifications',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Push Notifications'),
              subtitle: const Text('Receive notifications on this device'),
              value: _pushNotificationsEnabled,
              onChanged: (value) {
                setState(() {
                  _pushNotificationsEnabled = value;
                });
              },
            ),
            if (_pushNotificationsEnabled) ...[
              const Divider(),
              _buildNotificationOption(
                'Messages',
                'New messages from students and colleagues',
                _messageNotifications,
                (value) => setState(() => _messageNotifications = value),
              ),
              _buildNotificationOption(
                'Grades & Progress',
                'Student grade updates and progress reports',
                _gradeNotifications,
                (value) => setState(() => _gradeNotifications = value),
              ),
              _buildNotificationOption(
                'Assignments',
                'Assignment submissions and deadlines',
                _assignmentNotifications,
                (value) => setState(() => _assignmentNotifications = value),
              ),
              _buildNotificationOption(
                'Announcements',
                'School and course announcements',
                _announcementNotifications,
                (value) => setState(() => _announcementNotifications = value),
              ),
              _buildNotificationOption(
                'Reminders',
                'Calendar events and task reminders',
                _reminderNotifications,
                (value) => setState(() => _reminderNotifications = value),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmailNotificationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Email Notifications',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Email Notifications'),
              subtitle: const Text('Receive notifications via email'),
              value: _emailNotificationsEnabled,
              onChanged: (value) {
                setState(() {
                  _emailNotificationsEnabled = value;
                });
              },
            ),
            if (_emailNotificationsEnabled) ...[
              const Divider(),
              _buildNotificationOption(
                'Daily Digest',
                'Summary of daily activities',
                _dailyDigest,
                (value) => setState(() => _dailyDigest = value),
              ),
              _buildNotificationOption(
                'Weekly Report',
                'Weekly progress and analytics report',
                _weeklyReport,
                (value) => setState(() => _weeklyReport = value),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSoundVibrationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sound & Vibration',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Sound'),
              subtitle: const Text('Play sound for notifications'),
              value: _soundEnabled,
              onChanged: (value) {
                setState(() {
                  _soundEnabled = value;
                });
              },
            ),
            if (_soundEnabled) ...[
              ListTile(
                title: const Text('Notification Sound'),
                subtitle: Text(_notificationSound),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: _selectNotificationSound,
              ),
            ],
            const Divider(),
            SwitchListTile(
              title: const Text('Vibration'),
              subtitle: const Text('Vibrate for notifications'),
              value: _vibrationEnabled,
              onChanged: (value) {
                setState(() {
                  _vibrationEnabled = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuietHoursSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quiet Hours',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Quiet Hours'),
              subtitle: const Text('Disable notifications during specified hours'),
              value: _quietHoursEnabled,
              onChanged: (value) {
                setState(() {
                  _quietHoursEnabled = value;
                });
              },
            ),
            if (_quietHoursEnabled) ...[
              const Divider(),
              ListTile(
                title: const Text('Start Time'),
                subtitle: Text('${_quietStart.format(context)}'),
                trailing: const Icon(Icons.access_time),
                onTap: () => _selectTime(true),
              ),
              ListTile(
                title: const Text('End Time'),
                subtitle: Text('${_quietEnd.format(context)}'),
                trailing: const Icon(Icons.access_time),
                onTap: () => _selectTime(false),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationOption(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    );
  }

  void _selectNotificationSound() {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select Notification Sound'),
        children: [
          'Default',
          'Chime',
          'Bell',
          'Ping',
          'Alert',
        ].map((sound) => SimpleDialogOption(
          onPressed: () {
            setState(() {
              _notificationSound = sound;
            });
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Radio<String>(
                value: sound,
                groupValue: _notificationSound,
                onChanged: null,
              ),
              Text(sound),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.play_arrow),
                onPressed: () {
                  // TODO: Play sound preview
                },
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }

  void _selectTime(bool isStartTime) async {
    final time = await showTimePicker(
      context: context,
      initialTime: isStartTime ? _quietStart : _quietEnd,
    );

    if (time != null) {
      setState(() {
        if (isStartTime) {
          _quietStart = time;
        } else {
          _quietEnd = time;
        }
      });
    }
  }
}