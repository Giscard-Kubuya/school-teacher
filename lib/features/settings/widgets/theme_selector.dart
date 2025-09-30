import 'package:flutter/material.dart';
import '../services/theme_service.dart';

enum AppThemeMode {
  system,
  light,
  dark,
}

class ThemeSelectorScreen extends StatefulWidget {
  const ThemeSelectorScreen({super.key});

  @override
  State<ThemeSelectorScreen> createState() => _ThemeSelectorScreenState();
}

class _ThemeSelectorScreenState extends State<ThemeSelectorScreen> {
  AppThemeMode _selectedTheme = AppThemeMode.system;
  String _selectedAccentColor = 'green';

  final Map<String, Color> _accentColors = {
    'green': const Color(0xFF2E7D32),
    'blue': const Color(0xFF1976D2),
    'purple': const Color(0xFF7B1FA2),
    'red': const Color(0xFFD32F2F),
    'orange': const Color(0xFFF57C00),
    'teal': const Color(0xFF00796B),
    'indigo': const Color(0xFF303F9F),
    'pink': const Color(0xFFC2185B),
  };

  @override
  void initState() {
    super.initState();
    _loadCurrentSettings();
  }

  void _loadCurrentSettings() {
    // TODO: Load from theme service
    setState(() {
      _selectedTheme = AppThemeMode.system;
      _selectedAccentColor = 'green';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Theme & Appearance'),
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Theme Mode Section
          _buildSection(
            title: 'Theme Mode',
            child: Column(
              children: AppThemeMode.values.map((mode) {
                return _buildThemeOption(
                  mode: mode,
                  title: _getThemeModeTitle(mode),
                  subtitle: _getThemeModeSubtitle(mode),
                  icon: _getThemeModeIcon(mode),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 24),

          // Accent Color Section
          _buildSection(
            title: 'Accent Color',
            child: _buildColorGrid(),
          ),

          const SizedBox(height: 24),

          // Preview Section
          _buildSection(
            title: 'Preview',
            child: _buildThemePreview(),
          ),

          const SizedBox(height: 24),

          // Additional Appearance Options
          _buildSection(
            title: 'Additional Options',
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Dynamic Colors'),
                  subtitle: const Text('Use system accent colors (Android 12+)'),
                  value: false, // TODO: Implement dynamic colors
                  onChanged: (value) {
                    // TODO: Handle dynamic colors toggle
                  },
                ),
                SwitchListTile(
                  title: const Text('High Contrast'),
                  subtitle: const Text('Increase contrast for better accessibility'),
                  value: false, // TODO: Implement high contrast
                  onChanged: (value) {
                    // TODO: Handle high contrast toggle
                  },
                ),
                ListTile(
                  title: const Text('Text Size'),
                  subtitle: const Text('Adjust text size for better readability'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // TODO: Navigate to text size settings
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption({
    required AppThemeMode mode,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return RadioListTile<AppThemeMode>(
      value: mode,
      groupValue: _selectedTheme,
      onChanged: (value) {
        setState(() {
          _selectedTheme = value!;
        });
      },
      title: Text(title),
      subtitle: Text(subtitle),
      secondary: Icon(icon),
    );
  }

  Widget _buildColorGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: _accentColors.length,
      itemBuilder: (context, index) {
        final colorKey = _accentColors.keys.elementAt(index);
        final color = _accentColors[colorKey]!;
        final isSelected = _selectedAccentColor == colorKey;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedAccentColor = colorKey;
            });
          },
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
              border: isSelected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 3,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: isSelected
                ? const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 24,
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildThemePreview() {
    final selectedColor = _accentColors[_selectedAccentColor]!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getPreviewBackgroundColor(),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // App Bar Preview
          Container(
            height: 56,
            decoration: BoxDecoration(
              color: selectedColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                SizedBox(width: 16),
                Icon(Icons.menu, color: Colors.white),
                SizedBox(width: 16),
                Text(
                  'App Preview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                Spacer(),
                Icon(Icons.search, color: Colors.white),
                SizedBox(width: 8),
                Icon(Icons.more_vert, color: Colors.white),
                SizedBox(width: 16),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Content Preview
          Row(
            children: [
              CircleAvatar(
                backgroundColor: selectedColor,
                child: const Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sample Title',
                      style: TextStyle(
                        color: _getPreviewTextColor(),
                      ),
                    ),
                    Text(
                      'Sample subtitle text',
                      style: TextStyle(
                        color: _getPreviewTextColor().withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.favorite,
                color: selectedColor,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Button Preview
          ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(
              backgroundColor: selectedColor,
            ),
            child: const Text(
              'Sample Button',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPreviewBackgroundColor() {
    switch (_selectedTheme) {
      case AppThemeMode.light:
        return Colors.white;
      case AppThemeMode.dark:
        return const Color(0xFF121212);
      case AppThemeMode.system:
        return Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF121212)
            : Colors.white;
    }
  }

  Color _getPreviewTextColor() {
    switch (_selectedTheme) {
      case AppThemeMode.light:
        return Colors.black;
      case AppThemeMode.dark:
        return Colors.white;
      case AppThemeMode.system:
        return Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black;
    }
  }

  String _getThemeModeTitle(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return 'System Default';
      case AppThemeMode.light:
        return 'Light Mode';
      case AppThemeMode.dark:
        return 'Dark Mode';
    }
  }

  String _getThemeModeSubtitle(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return 'Follow system setting';
      case AppThemeMode.light:
        return 'Always use light theme';
      case AppThemeMode.dark:
        return 'Always use dark theme';
    }
  }

  IconData _getThemeModeIcon(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return Icons.settings;
      case AppThemeMode.light:
        return Icons.light_mode;
      case AppThemeMode.dark:
        return Icons.dark_mode;
    }
  }

  void _saveSettings() {
    // TODO: Save to theme service
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Theme settings saved')),
    );
    Navigator.pop(context);
  }
}