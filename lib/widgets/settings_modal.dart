import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/app_settings.dart';
import '../services/app_blocker_service.dart';
import 'cloud_sync_card.dart';

class SettingsModal extends StatefulWidget {
  final AppSettings settings;
  final ThemeMode currentThemeMode;
  final Function(ThemeMode) onThemeChanged;
  final VoidCallback onRequestBackgroundUsage;
  final Function(AppSettings) onSaveSettings;
  final Future<void> Function()? onDataRestored;
  final Future<void> Function()? onSyncNow;

  const SettingsModal({
    super.key,
    required this.settings,
    required this.currentThemeMode,
    required this.onThemeChanged,
    required this.onRequestBackgroundUsage,
    required this.onSaveSettings,
    this.onDataRestored,
    this.onSyncNow,
  });

  @override
  State<SettingsModal> createState() => _SettingsModalState();
}

class _SettingsModalState extends State<SettingsModal> {
  final AppBlockerService _appBlockerService = AppBlockerService();

  late TextEditingController _pomodoroController;
  late TextEditingController _shortBreakController;
  late TextEditingController _longBreakController;
  late int _sessionsBeforeLongBreak;
  late bool _autoStartBreaks;
  late bool _autoStartFocus;
  late bool _blockerDefault;
  late bool _hapticEnabled;
  late bool _notificationsEnabled;
  late ThemeMode _tempTheme;

  bool _accessibilityGranted = false;
  bool _batteryExemptGranted = false;
  bool _notificationPermissionGranted = false;

  bool get _isAndroid => AppBlockerService.isSupportedPlatform;

  @override
  void initState() {
    super.initState();
    _pomodoroController = TextEditingController(
      text: widget.settings.defaultPomodoroMinutes.toString(),
    );
    _shortBreakController = TextEditingController(
      text: widget.settings.shortBreakMinutes.toString(),
    );
    _longBreakController = TextEditingController(
      text: widget.settings.longBreakMinutes.toString(),
    );
    _sessionsBeforeLongBreak = widget.settings.sessionsBeforeLongBreak;
    _autoStartBreaks = widget.settings.autoStartBreaks;
    _autoStartFocus = widget.settings.autoStartFocus;
    _blockerDefault = widget.settings.defaultAppBlockerEnabled;
    _hapticEnabled = widget.settings.hapticFeedbackEnabled;
    _notificationsEnabled = widget.settings.notificationsEnabled;
    _tempTheme = widget.currentThemeMode;

    if (_isAndroid) {
      _refreshPermissions();
    }
  }

  @override
  void dispose() {
    _pomodoroController.dispose();
    _shortBreakController.dispose();
    _longBreakController.dispose();
    super.dispose();
  }

  AppSettings _buildUpdatedSettings() {
    return widget.settings.copyWith(
      defaultPomodoroMinutes:
          (int.tryParse(_pomodoroController.text) ?? widget.settings.defaultPomodoroMinutes)
              .clamp(1, 180),
      shortBreakMinutes:
          (int.tryParse(_shortBreakController.text) ?? widget.settings.shortBreakMinutes)
              .clamp(1, 60),
      longBreakMinutes:
          (int.tryParse(_longBreakController.text) ?? widget.settings.longBreakMinutes)
              .clamp(1, 90),
      sessionsBeforeLongBreak: _sessionsBeforeLongBreak,
      autoStartBreaks: _autoStartBreaks,
      autoStartFocus: _autoStartFocus,
      defaultAppBlockerEnabled: _blockerDefault,
      hapticFeedbackEnabled: _hapticEnabled,
      notificationsEnabled: _notificationsEnabled,
    );
  }

  /// Persists switch toggles immediately so closing the modal never drops changes.
  void _persistQuickSettings() {
    widget.onSaveSettings(_buildUpdatedSettings());
  }

  Future<void> _refreshPermissions() async {
    final acc = await _appBlockerService.checkAccessibilityPermission();
    final bat = await _appBlockerService.checkBatteryOptimization();
    final not = await _appBlockerService.checkNotificationPermission();

    if (mounted) {
      setState(() {
        _accessibilityGranted = acc;
        _batteryExemptGranted = bat;
        _notificationPermissionGranted = not;
      });
    }
  }

  Future<void> _exportData() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File backup export is supported on mobile and desktop apps.')),
      );
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, dynamic>{};
      for (final key in prefs.getKeys()) {
        if (key.startsWith('flowstate_')) {
          data[key] = prefs.get(key);
        }
      }
      final jsonString = jsonEncode(data);
      final bytes = Uint8List.fromList(utf8.encode(jsonString));

      final outputUri = await FilePicker.saveFile(
        dialogTitle: 'Save Backup File',
        fileName: 'flowstate_backup.json',
        bytes: bytes,
        mimeType: 'application/json',
      );

      if (outputUri != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup exported successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting backup: $e')),
        );
      }
    }
  }

  Future<void> _importData() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File backup import is supported on mobile and desktop apps.')),
      );
      return;
    }
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result.isNotEmpty) {
        final bytes = await result.first.readAsBytes();
        final jsonString = utf8.decode(bytes);
        final decoded = jsonDecode(jsonString);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Backup file must be a JSON object.');
        }
        final validEntries = decoded.entries.where((e) => e.key.startsWith('flowstate_')).toList();
        if (validEntries.isEmpty) {
          throw const FormatException('No FlowState backup data found in this file.');
        }

        final prefs = await SharedPreferences.getInstance();
        for (final entry in validEntries) {
          final key = entry.key;
          final value = entry.value;
          if (value is String) {
            await prefs.setString(key, value);
          } else if (value is int) {
            await prefs.setInt(key, value);
          } else if (value is bool) {
            await prefs.setBool(key, value);
          } else if (value is double) {
            await prefs.setDouble(key, value);
          } else if (value is List) {
            await prefs.setStringList(key, value.map((e) => e.toString()).toList());
          }
        }

        await widget.onDataRestored?.call();

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backup restored successfully!'),
              backgroundColor: AppConstants.primaryForestDark,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing backup: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - bottomInset;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (availableHeight * 0.92).clamp(240.0, double.infinity),
          ),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.tune, color: AppConstants.primaryForest, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Preferences',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Appearance
            const Text('Appearance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode),
                  ),
                ],
                selected: {_tempTheme},
                onSelectionChanged: (selection) {
                  setState(() => _tempTheme = selection.first);
                  widget.onThemeChanged(selection.first);
                },
              ),
            ),
            const SizedBox(height: 18),

            // Pomodoro Intervals
            const Text('Pomodoro Timer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pomodoroController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Focus (m)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _shortBreakController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Short (m)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _longBreakController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Long (m)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _sessionsBeforeLongBreak,
              decoration: InputDecoration(
                labelText: 'Sessions before Long Break',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: [2, 3, 4, 5, 6]
                  .map((n) => DropdownMenuItem(value: n, child: Text('$n focus sessions')))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _sessionsBeforeLongBreak = val);
              },
            ),
            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.coffee_outlined, color: AppConstants.accentTeal),
              title: const Text('Auto-start Breaks'),
              subtitle: const Text('Start Short/Long Break automatically after Focus'),
              value: _autoStartBreaks,
              activeThumbColor: AppConstants.primaryForest,
              onChanged: (val) {
                setState(() => _autoStartBreaks = val);
                _persistQuickSettings();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.play_arrow_outlined, color: AppConstants.primaryForest),
              title: const Text('Auto-start Next Focus'),
              subtitle: const Text('Start next Pomodoro automatically after Break'),
              value: _autoStartFocus,
              activeThumbColor: AppConstants.primaryForest,
              onChanged: (val) {
                setState(() => _autoStartFocus = val);
                _persistQuickSettings();
              },
            ),
            if (_isAndroid)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.block, color: AppConstants.errorRed),
                title: const Text('App Blocker Enabled by Default'),
                subtitle: const Text('Block distracting apps during focus sessions'),
                value: _blockerDefault,
                activeThumbColor: AppConstants.primaryForest,
                onChanged: (val) {
                  setState(() => _blockerDefault = val);
                  _persistQuickSettings();
                },
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.vibration, color: AppConstants.primaryForest),
              title: const Text('Haptic Feedback'),
              value: _hapticEnabled,
              activeThumbColor: AppConstants.primaryForest,
              onChanged: (val) {
                setState(() => _hapticEnabled = val);
                _persistQuickSettings();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_active_outlined, color: AppConstants.primaryForest),
              title: const Text('Notifications'),
              value: _notificationsEnabled,
              activeThumbColor: AppConstants.primaryForest,
              onChanged: (val) {
                setState(() => _notificationsEnabled = val);
                _persistQuickSettings();
              },
            ),

            // Android-only permissions section
            if (_isAndroid) ...[
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Android Permissions',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 18),
                    tooltip: 'Refresh permission status',
                    onPressed: _refreshPermissions,
                  ),
                ],
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.block,
                  color: _accessibilityGranted ? AppConstants.primaryForest : Colors.amber,
                ),
                title: const Text('App Blocker Accessibility Service'),
                subtitle: Text(
                  _accessibilityGranted
                      ? 'Ready to block distractions.'
                      : 'Required to intercept blocked apps.',
                ),
                trailing: OutlinedButton(
                  onPressed: () => _appBlockerService.openAccessibilitySettings(),
                  child: Text(_accessibilityGranted ? 'Manage' : 'Grant'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.battery_charging_full,
                  color: _batteryExemptGranted ? AppConstants.primaryForest : Colors.amber,
                ),
                title: const Text('Battery Exemption'),
                subtitle: Text(
                  _batteryExemptGranted
                      ? 'Timer runs reliably in background.'
                      : 'Prevents OS from pausing timer.',
                ),
                trailing: OutlinedButton(
                  onPressed: () => _appBlockerService.requestBatteryOptimization(),
                  child: Text(_batteryExemptGranted ? 'Manage' : 'Grant'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.notifications_active,
                  color: _notificationPermissionGranted ? AppConstants.primaryForest : Colors.amber,
                ),
                title: const Text('System Notifications'),
                subtitle: Text(
                  _notificationPermissionGranted ? 'Active.' : 'Disabled in system settings.',
                ),
                trailing: OutlinedButton(
                  onPressed: () => _appBlockerService.openNotificationSettings(),
                  child: Text(_notificationPermissionGranted ? 'Manage' : 'Grant'),
                ),
              ),
            ],

            const Divider(),
            CloudSyncCard(
              onSyncNow: widget.onSyncNow ?? () async {},
            ),
            if (!kIsWeb) ...[
              const Divider(),
              const Text('Backup & Restore', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 4),
              const Text(
                'Android Auto Backup saves your data for reinstalls. Use Export/Import for manual backups.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.download),
                      label: const Text('Export'),
                      onPressed: _exportData,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.upload),
                      label: const Text('Import'),
                      onPressed: _importData,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryForestDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  widget.onSaveSettings(_buildUpdatedSettings());
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Preferences saved.'),
                      backgroundColor: AppConstants.primaryForestDark,
                    ),
                  );
                },
              ),
            ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}
