import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/app_info.dart';
import '../models/app_settings.dart';
import '../models/task.dart';
import '../models/tree_species.dart';
import '../services/app_blocker_service.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../widgets/ambient_sound_selector.dart';
import '../widgets/app_blocker_list.dart';
import '../widgets/timer_display.dart';

class TimerTab extends StatefulWidget {
  final Task? activeTask;
  final bool isTimerRunning;
  final AppSettings settings;
  final VoidCallback onPauseTimer;
  final VoidCallback onResumeTimer;
  final VoidCallback onSelectTaskPrompt;
  final VoidCallback onClearActiveTask;
  final VoidCallback onCompleteActiveTask;
  final VoidCallback onOpenSpeciesPicker;
  final void Function(int durationMinutes, DateTime startedAt) onSessionCompleted;
  final void Function(int elapsedSeconds, int plannedMinutes, DateTime startedAt) onSessionAbandoned;

  const TimerTab({
    super.key,
    required this.activeTask,
    required this.isTimerRunning,
    required this.settings,
    required this.onPauseTimer,
    required this.onResumeTimer,
    required this.onSelectTaskPrompt,
    required this.onClearActiveTask,
    required this.onCompleteActiveTask,
    required this.onOpenSpeciesPicker,
    required this.onSessionCompleted,
    required this.onSessionAbandoned,
  });

  @override
  State<TimerTab> createState() => _TimerTabState();
}

class _TimerTabState extends State<TimerTab> with WidgetsBindingObserver {
  final AudioService _audioService = AudioService();
  final AppBlockerService _appBlockerService = AppBlockerService();
  final StorageService _storageService = StorageService();

  TimerMode _mode = TimerMode.focus;
  int _customFocusMinutes = 25;
  int _totalSessionSeconds = 25 * 60;
  int _secondsLeft = 25 * 60;
  int _completedInCycle = 0;
  DateTime? _sessionStartedAt;
  Timer? _tickTimer;
  StreamSubscription<Map<String, dynamic>?>? _serviceSubscription;
  StreamSubscription<Map<String, dynamic>?>? _completionSubscription;
  StreamSubscription<Map<String, dynamic>?>? _phaseSubscription;

  late bool _isAppBlockerEnabled;
  late List<AppInfo> _appsToBlock;

  String _selectedSound = 'None';
  double _soundVolume = 0.7;
  double _preMuteVolume = 0.7;

  bool get _isMobilePlatform => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get _isAndroid => AppBlockerService.isSupportedPlatform;

  @override
  void initState() {
    super.initState();
    _customFocusMinutes = widget.settings.defaultPomodoroMinutes;
    _isAppBlockerEnabled = widget.settings.defaultAppBlockerEnabled;
    _appsToBlock = List.from(AppConstants.defaultAppsToBlock);
    _applyModeDuration(TimerMode.focus, resetLeft: true);

    WidgetsBinding.instance.addObserver(this);
    if (_isAndroid) {
      _loadAppBlockerStates();
      _loadInstalledApps();
    }

    if (_isMobilePlatform) {
      _serviceSubscription = FlutterBackgroundService().on('update').listen((event) {
        if (!mounted || event == null) return;
        setState(() {
          _secondsLeft = (event['secondsLeft'] as num?)?.toInt() ?? _secondsLeft;
          final modeStr = event['mode'] as String?;
          if (modeStr != null) {
            _mode = TimerMode.values.firstWhere((m) => m.name == modeStr, orElse: () => _mode);
          }
          final cycle = (event['completedInCycle'] as num?)?.toInt();
          if (cycle != null) _completedInCycle = cycle;
        });
      });

      _completionSubscription = FlutterBackgroundService().on('timerCompleted').listen((event) {
        if (!mounted) return;
        _handleBackgroundTimerCompleted(event);
      });

      _phaseSubscription = FlutterBackgroundService().on('phaseChanged').listen((event) {
        if (!mounted || event == null) return;
        final modeStr = event['mode'] as String?;
        final nextMode = TimerMode.values.firstWhere(
          (m) => m.name == modeStr,
          orElse: () => _mode,
        );
        final nextTotal = (event['totalSeconds'] as num?)?.toInt() ?? _totalSessionSeconds;
        final nextLeft = (event['secondsLeft'] as num?)?.toInt() ?? nextTotal;
        final nextCycle = (event['completedInCycle'] as num?)?.toInt() ?? _completedInCycle;
        final startedMs = (event['startedAtMs'] as num?)?.toInt();

        setState(() {
          _mode = nextMode;
          _totalSessionSeconds = nextTotal;
          _secondsLeft = nextLeft;
          _completedInCycle = nextCycle;
          _sessionStartedAt = startedMs != null
              ? DateTime.fromMillisecondsSinceEpoch(startedMs)
              : DateTime.now();
        });
        _saveTimerState();
        if (nextMode == TimerMode.focus) {
          _audioService.playAmbientSound(_selectedSound, _soundVolume);
        } else {
          _audioService.stopAmbientSound();
          _updateNativeAppBlocker(false);
        }
      });
    }

    _restorePersistedTimer();
  }

  void _applyModeDuration(TimerMode mode, {bool resetLeft = true}) {
    _mode = mode;
    final mins = switch (mode) {
      TimerMode.focus => widget.activeTask?.durationMinutes ?? _customFocusMinutes,
      TimerMode.shortBreak => widget.settings.shortBreakMinutes,
      TimerMode.longBreak => widget.settings.longBreakMinutes,
    };
    _totalSessionSeconds = mins * 60;
    if (resetLeft) {
      _secondsLeft = _totalSessionSeconds;
      _sessionStartedAt = null;
    }
  }

  Future<void> _saveTimerState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_timer_running', widget.isTimerRunning);
      await prefs.setInt('seconds_left', _secondsLeft);
      await prefs.setString('timer_mode', _mode.name);
      await prefs.setInt('total_session_seconds', _totalSessionSeconds);
      await prefs.setInt('completed_in_cycle', _completedInCycle);
      if (widget.isTimerRunning && _secondsLeft > 0) {
        final targetEndMs =
            DateTime.now().add(Duration(seconds: _secondsLeft)).millisecondsSinceEpoch;
        await prefs.setInt('target_end_time_ms', targetEndMs);
      } else {
        await prefs.remove('target_end_time_ms');
      }
      if (_sessionStartedAt != null) {
        await prefs.setInt('session_started_at_ms', _sessionStartedAt!.millisecondsSinceEpoch);
      } else {
        await prefs.remove('session_started_at_ms');
      }
    } catch (e) {
      debugPrint('Error saving timer state: $e');
    }
  }

  Future<void> _clearTimerState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_timer_running', false);
      await prefs.remove('seconds_left');
      await prefs.remove('timer_mode');
      await prefs.remove('total_session_seconds');
      await prefs.remove('target_end_time_ms');
      await prefs.remove('session_started_at_ms');
    } catch (e) {
      debugPrint('Error clearing timer state: $e');
    }
  }

  Future<void> _restorePersistedTimer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString('timer_mode');
      final savedTotal = prefs.getInt('total_session_seconds');
      final savedSeconds = prefs.getInt('seconds_left');
      final wasRunning = prefs.getBool('is_timer_running') ?? false;
      final targetEndMs = prefs.getInt('target_end_time_ms');
      final startedAtMs = prefs.getInt('session_started_at_ms');
      final savedCycle = prefs.getInt('completed_in_cycle');

      if (!mounted) return;
      if (savedCycle != null) {
        _completedInCycle = savedCycle;
      }

      if (savedMode != null && savedTotal != null && savedTotal > 0) {
        final mode = TimerMode.values.firstWhere(
          (m) => m.name == savedMode,
          orElse: () => TimerMode.focus,
        );
        final startedAt = startedAtMs != null
            ? DateTime.fromMillisecondsSinceEpoch(startedAtMs)
            : null;

        if (wasRunning && targetEndMs != null) {
          final remaining =
              DateTime.fromMillisecondsSinceEpoch(targetEndMs).difference(DateTime.now()).inSeconds;
          if (remaining <= 0) {
            // Session finished while the app was closed!
            setState(() {
              _mode = mode;
              _totalSessionSeconds = savedTotal;
              _secondsLeft = 0;
              _sessionStartedAt = startedAt;
            });
            _handleTimerCompleted();
            return;
          } else {
            setState(() {
              _mode = mode;
              _totalSessionSeconds = savedTotal;
              _secondsLeft = remaining;
              _sessionStartedAt = startedAt;
            });
            if (!widget.isTimerRunning) {
              widget.onResumeTimer();
            }
            return;
          }
        }

        if (savedSeconds != null && savedSeconds > 0 && savedSeconds < savedTotal) {
          setState(() {
            _mode = mode;
            _totalSessionSeconds = savedTotal;
            _secondsLeft = savedSeconds;
            _sessionStartedAt = startedAt;
          });
        }
      }
    } catch (e) {
      debugPrint('Error restoring timer: $e');
    }
  }

  Future<void> _loadAppBlockerStates() async {
    final savedStates = await _storageService.loadBlockedAppStates();
    if (savedStates.isNotEmpty && mounted) {
      setState(() {
        for (final app in _appsToBlock) {
          if (savedStates.containsKey(app.packageName)) {
            app.isBlocked = savedStates[app.packageName]!;
          }
        }
      });
    }
  }

  Future<void> _saveAppBlockerStates() async {
    final Map<String, bool> states = {
      for (final app in _appsToBlock) app.packageName: app.isBlocked,
    };
    await _storageService.saveBlockedAppStates(states);
  }

  Future<void> _loadInstalledApps() async {
    final apps = await _appBlockerService.loadInstalledApps();
    if (apps.isNotEmpty && mounted) {
      setState(() {
        _appsToBlock = apps;
      });
    }
  }

  @override
  void didUpdateWidget(covariant TimerTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    final taskChanged = widget.activeTask?.id != oldWidget.activeTask?.id;
    final taskDurationChanged = widget.activeTask != null &&
        oldWidget.activeTask != null &&
        widget.activeTask!.id == oldWidget.activeTask!.id &&
        widget.activeTask!.durationMinutes != oldWidget.activeTask!.durationMinutes;
    final defaultMinsChanged =
        widget.settings.defaultPomodoroMinutes != oldWidget.settings.defaultPomodoroMinutes;
    final shortBreakChanged =
        widget.settings.shortBreakMinutes != oldWidget.settings.shortBreakMinutes;
    final longBreakChanged =
        widget.settings.longBreakMinutes != oldWidget.settings.longBreakMinutes;
    final runningChanged = widget.isTimerRunning != oldWidget.isTimerRunning;
    final blockerSettingChanged =
        widget.settings.defaultAppBlockerEnabled != oldWidget.settings.defaultAppBlockerEnabled;

    if (blockerSettingChanged) {
      _isAppBlockerEnabled = widget.settings.defaultAppBlockerEnabled;
    }

    if (_isMobilePlatform &&
        (widget.settings.autoStartBreaks != oldWidget.settings.autoStartBreaks ||
            widget.settings.autoStartFocus != oldWidget.settings.autoStartFocus)) {
      FlutterBackgroundService().invoke('updateAutoStart', {
        'autoStartBreaks': widget.settings.autoStartBreaks,
        'autoStartFocus': widget.settings.autoStartFocus,
      });
    }

    if (defaultMinsChanged) {
      _customFocusMinutes = widget.settings.defaultPomodoroMinutes;
    }

    if (taskChanged) {
      if (widget.activeTask != null || !widget.isTimerRunning) {
        _tickTimer?.cancel();
        setState(() {
          _applyModeDuration(TimerMode.focus, resetLeft: true);
        });
        _clearTimerState();
      }
    } else if ((taskDurationChanged && _mode == TimerMode.focus && !widget.isTimerRunning) ||
        (defaultMinsChanged && _mode == TimerMode.focus && !widget.isTimerRunning && widget.activeTask == null) ||
        (shortBreakChanged && _mode == TimerMode.shortBreak && !widget.isTimerRunning) ||
        (longBreakChanged && _mode == TimerMode.longBreak && !widget.isTimerRunning)) {
      setState(() {
        _applyModeDuration(_mode, resetLeft: true);
      });
    }

    if (runningChanged) {
      if (widget.isTimerRunning) {
        _startTimer();
      } else {
        _pauseTimersInternal();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _serviceSubscription?.cancel();
    _completionSubscription?.cancel();
    _phaseSubscription?.cancel();
    _tickTimer?.cancel();
    _audioService.stopAmbientSound();
    _audioService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _isAndroid &&
        widget.isTimerRunning &&
        _isAppBlockerEnabled &&
        _mode == TimerMode.focus) {
      _appBlockerService.checkPermissions().then((hasPermission) {
        if (!hasPermission && mounted) {
          _showPermissionDialog();
          widget.onPauseTimer();
        }
      });
    }
  }

  Future<void> _updateNativeAppBlocker(bool enable) async {
    if (_isAndroid) {
      await _appBlockerService.updateNativeAppBlocker(enable, _appsToBlock);
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'To block distracting apps during focus sessions, enable "FlowState App Blocker" in Accessibility Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Timer Only'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _appBlockerService.openAccessibilitySettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _startTimer() async {
    _sessionStartedAt ??= DateTime.now();

    if (_isAndroid && _isAppBlockerEnabled && _mode == TimerMode.focus) {
      final hasPermission = await _appBlockerService.checkPermissions();
      if (!hasPermission) {
        _showPermissionDialog();
        widget.onPauseTimer();
        return;
      }
      await _updateNativeAppBlocker(true);
    }

    if (_isMobilePlatform) {
      final service = FlutterBackgroundService();
      final isRunning = await service.isRunning();
      if (!isRunning) {
        await service.startService();
      }

      final focusMins = widget.activeTask?.durationMinutes ?? _customFocusMinutes;
      service.invoke('startTimer', {
        'secondsLeft': _secondsLeft,
        'seconds': _secondsLeft,
        'sessionDurationSeconds': _totalSessionSeconds,
        'mode': _mode.name,
        'isBreak': _mode != TimerMode.focus,
        'taskTitle': _mode == TimerMode.focus
            ? (widget.activeTask?.title ?? 'Deep Focus')
            : (_mode == TimerMode.longBreak ? 'Long Break' : 'Short Break'),
        'focusTaskTitle': widget.activeTask?.title ?? 'Deep Focus',
        'estimatedPomodoros': widget.activeTask?.estimatedPomodoros ?? 1,
        'completedPomodoros': widget.activeTask?.completedPomodoros ?? 0.0,
        'completedInCycle': _completedInCycle,
        'sessionsBeforeLongBreak': widget.settings.sessionsBeforeLongBreak,
        'focusMinutes': focusMins,
        'shortBreakMinutes': widget.settings.shortBreakMinutes,
        'longBreakMinutes': widget.settings.longBreakMinutes,
        'autoStartBreaks': widget.settings.autoStartBreaks,
        'autoStartFocus': widget.settings.autoStartFocus,
      });
    } else {
      _tickTimer?.cancel();
      _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _secondsLeft--;
        });
        if (_secondsLeft <= 0) {
          _tickTimer?.cancel();
          _handleTimerCompleted();
        } else {
          _saveTimerState();
        }
      });
    }

    await _saveTimerState();
    unawaited(
      SyncService.instance.pushActiveTimer(
        isRunning: true,
        mode: _mode.name,
        totalSeconds: _totalSessionSeconds,
        secondsLeft: _secondsLeft,
        targetEndTime: DateTime.now().add(Duration(seconds: _secondsLeft)),
        startedAt: _sessionStartedAt,
        taskId: widget.activeTask?.id,
        taskTitle: widget.activeTask?.title,
        treeSpeciesId: widget.settings.selectedTreeSpeciesId,
      ),
    );
    if (_mode == TimerMode.focus) {
      await _audioService.playAmbientSound(_selectedSound, _soundVolume);
    }
  }

  void _pauseTimersInternal() {
    if (_isMobilePlatform) {
      FlutterBackgroundService().invoke('pauseTimer');
    } else {
      _tickTimer?.cancel();
    }
    _saveTimerState();
    unawaited(
      SyncService.instance.pushActiveTimer(
        isRunning: false,
        mode: _mode.name,
        totalSeconds: _totalSessionSeconds,
        secondsLeft: _secondsLeft,
        startedAt: _sessionStartedAt,
        taskId: widget.activeTask?.id,
        taskTitle: widget.activeTask?.title,
        treeSpeciesId: widget.settings.selectedTreeSpeciesId,
      ),
    );
    _updateNativeAppBlocker(false);
    _audioService.stopAmbientSound();
  }

  void _handleBackgroundTimerCompleted(Map<String, dynamic>? event) {
    if (widget.settings.hapticFeedbackEnabled) {
      HapticFeedback.heavyImpact();
    }

    final completedModeStr = (event?['completedMode'] as String?) ?? _mode.name;
    final completedMode = TimerMode.values.firstWhere(
      (m) => m.name == completedModeStr,
      orElse: () => _mode,
    );
    final plannedMinutes = (event?['plannedMinutes'] as num?)?.toInt() ?? (_totalSessionSeconds ~/ 60);
    final startedAtMs = (event?['startedAtMs'] as num?)?.toInt();
    final startedAt = startedAtMs != null
        ? DateTime.fromMillisecondsSinceEpoch(startedAtMs)
        : (_sessionStartedAt ?? DateTime.now().subtract(Duration(minutes: plannedMinutes)));
    final cycleFromService = (event?['completedInCycle'] as num?)?.toInt();
    final autoStartedNext = (event?['autoStartedNext'] as bool?) ?? false;

    if (cycleFromService != null) {
      _completedInCycle = cycleFromService;
    } else if (completedMode == TimerMode.focus) {
      _completedInCycle++;
    }

    if (completedMode == TimerMode.focus) {
      widget.onSessionCompleted(plannedMinutes, startedAt);
      _updateNativeAppBlocker(false);
    }

    final nextModeStr = event?['nextMode'] as String?;
    final nextMode = nextModeStr != null
        ? TimerMode.values.firstWhere(
            (m) => m.name == nextModeStr,
            orElse: () => completedMode == TimerMode.focus
                ? ((_completedInCycle % widget.settings.sessionsBeforeLongBreak == 0)
                    ? TimerMode.longBreak
                    : TimerMode.shortBreak)
                : TimerMode.focus,
          )
        : (completedMode == TimerMode.focus
            ? ((_completedInCycle % widget.settings.sessionsBeforeLongBreak == 0)
                ? TimerMode.longBreak
                : TimerMode.shortBreak)
            : TimerMode.focus);

    final nextTotal = (event?['nextTotalSeconds'] as num?)?.toInt();

    setState(() {
      _applyModeDuration(nextMode, resetLeft: true);
      if (nextTotal != null && nextTotal > 0) {
        _totalSessionSeconds = nextTotal;
        _secondsLeft = nextTotal;
      }
      if (autoStartedNext) {
        _sessionStartedAt = DateTime.now();
      }
    });

    if (autoStartedNext) {
      // Service already transitioned & kept running; keep UI state running without racing pauseTimer.
      _saveTimerState();
      if (!widget.isTimerRunning) {
        widget.onResumeTimer();
      }
      if (nextMode == TimerMode.focus) {
        _audioService.playAmbientSound(_selectedSound, _soundVolume);
        if (_isAndroid && _isAppBlockerEnabled) {
          _appBlockerService.checkPermissions().then((ok) {
            if (ok) _updateNativeAppBlocker(true);
          });
        }
      } else {
        _audioService.stopAmbientSound();
      }
    } else {
      _audioService.stopAmbientSound();
      _clearTimerState();
      if (widget.isTimerRunning) {
        widget.onPauseTimer();
      }
    }
  }

  void _handleTimerCompleted() {
    if (widget.settings.hapticFeedbackEnabled) {
      HapticFeedback.heavyImpact();
    }
    _tickTimer?.cancel();
    _audioService.stopAmbientSound();
    _updateNativeAppBlocker(false);

    final completedMode = _mode;
    final plannedMinutes = _totalSessionSeconds ~/ 60;
    final startedAt =
        _sessionStartedAt ?? DateTime.now().subtract(Duration(seconds: _totalSessionSeconds));

    if (completedMode == TimerMode.focus) {
      _completedInCycle++;
      widget.onSessionCompleted(plannedMinutes, startedAt);

      final isLongBreakNext =
          _completedInCycle % widget.settings.sessionsBeforeLongBreak == 0;
      setState(() {
        _applyModeDuration(
          isLongBreakNext ? TimerMode.longBreak : TimerMode.shortBreak,
          resetLeft: true,
        );
      });

      if (widget.settings.autoStartBreaks) {
        _startTimer();
      } else {
        _clearTimerState();
        if (widget.isTimerRunning) widget.onPauseTimer();
      }
    } else {
      setState(() {
        _applyModeDuration(TimerMode.focus, resetLeft: true);
      });
      if (widget.settings.autoStartFocus) {
        _startTimer();
      } else {
        _clearTimerState();
        if (widget.isTimerRunning) widget.onPauseTimer();
      }
    }
  }

  Future<void> _confirmGiveUp() async {
    final elapsedSeconds = (_totalSessionSeconds - _secondsLeft).clamp(0, _totalSessionSeconds);
    if (elapsedSeconds < 10) {
      _resetWithoutWither();
      return;
    }

    final shouldGiveUp = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppConstants.errorRed),
            SizedBox(width: 8),
            Text('Give up this tree?'),
          ],
        ),
        content: const Text(
          'Your growing tree will wither and be planted dry in your forest if you stop now.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Focusing'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Give Up'),
          ),
        ],
      ),
    );

    if (shouldGiveUp == true && mounted) {
      // Guard against the timer finishing while the confirmation dialog was open
      if (_secondsLeft <= 0 || _mode != TimerMode.focus) return;
      final startedAt = _sessionStartedAt ?? DateTime.now().subtract(Duration(seconds: elapsedSeconds));
      final plannedMinutes = _totalSessionSeconds ~/ 60;
      _resetWithoutWither();
      widget.onSessionAbandoned(elapsedSeconds, plannedMinutes, startedAt);
    }
  }

  void _resetWithoutWither() {
    if (_isMobilePlatform) {
      FlutterBackgroundService().invoke('pauseTimer');
    } else {
      _tickTimer?.cancel();
    }
    setState(() {
      _applyModeDuration(_mode, resetLeft: true);
    });
    _clearTimerState();
    if (widget.isTimerRunning) {
      widget.onPauseTimer();
    }
    _updateNativeAppBlocker(false);
    _audioService.stopAmbientSound();
  }

  void _skipBreak() {
    _pauseTimersInternal();
    _clearTimerState();
    setState(() {
      _applyModeDuration(TimerMode.focus, resetLeft: true);
    });
    if (widget.isTimerRunning) {
      widget.onPauseTimer();
    }
  }

  void _handleModeChanged(TimerMode newMode) {
    if (widget.isTimerRunning) return;
    setState(() {
      _applyModeDuration(newMode, resetLeft: true);
    });
    _clearTimerState();
  }

  void _handlePresetSelected(int minutes) {
    if (widget.isTimerRunning || widget.activeTask != null) return;
    setState(() {
      _customFocusMinutes = minutes;
      _applyModeDuration(TimerMode.focus, resetLeft: true);
    });
  }

  void _handleSoundSelected(String? val) {
    if (val == null) return;
    setState(() {
      _selectedSound = val;
    });
    if (widget.isTimerRunning && _mode == TimerMode.focus) {
      _audioService.playAmbientSound(_selectedSound, _soundVolume);
    } else {
      _audioService.stopAmbientSound();
    }
  }

  void _handleVolumeChanged(double newVol) {
    setState(() {
      _soundVolume = newVol;
      if (newVol > 0) {
        _preMuteVolume = newVol;
      }
    });
    _audioService.setVolume(newVol);
  }

  void _handleToggleMute() {
    setState(() {
      _soundVolume = _soundVolume > 0 ? 0 : _preMuteVolume;
    });
    _audioService.setVolume(_soundVolume);
  }

  void _handleAppToggled(int index) {
    setState(() {
      _appsToBlock[index].isBlocked = !_appsToBlock[index].isBlocked;
    });
    _saveAppBlockerStates();
  }

  void _handleBlockAll() {
    setState(() {
      for (final app in _appsToBlock) {
        app.isBlocked = true;
      }
    });
    _saveAppBlockerStates();
  }

  void _handleAllowAll() {
    setState(() {
      for (final app in _appsToBlock) {
        app.isBlocked = false;
      }
    });
    _saveAppBlockerStates();
  }

  Widget _buildTimerScrollContent() {
    final selectedSpecies = TreeSpecies.byId(widget.settings.selectedTreeSpeciesId);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              TimerDisplay(
                activeTask: widget.activeTask,
                mode: _mode,
                isTimerRunning: widget.isTimerRunning,
                secondsLeft: _secondsLeft,
                totalSessionSeconds: _totalSessionSeconds,
                completedInCycle: _completedInCycle,
                sessionsBeforeLongBreak: widget.settings.sessionsBeforeLongBreak,
                selectedSpecies: selectedSpecies,
                onSelectTaskPrompt: widget.onSelectTaskPrompt,
                onClearActiveTask: () {
                  widget.onClearActiveTask();
                  setState(() {
                    _applyModeDuration(TimerMode.focus, resetLeft: true);
                  });
                },
                onCompleteActiveTask: widget.onCompleteActiveTask,
                onTapTree: widget.onOpenSpeciesPicker,
                onModeChanged: _handleModeChanged,
                onSelectDurationPreset: _handlePresetSelected,
                onPauseTimer: widget.onPauseTimer,
                onResumeTimer: widget.onResumeTimer,
                onStopTimer: _confirmGiveUp,
                onSkipBreak: _skipBreak,
              ),
              const SizedBox(height: 24),
              AmbientSoundSelector(
                selectedSound: _selectedSound,
                soundVolume: _soundVolume,
                onSoundSelected: _handleSoundSelected,
                onVolumeChanged: _handleVolumeChanged,
                onToggleMute: _handleToggleMute,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show Android App Blocker sub-tab only on Android devices
    if (!_isAndroid) {
      return _buildTimerScrollContent();
    }

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: AppConstants.primaryForest,
            labelColor: AppConstants.primaryForest,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.park, size: 16), SizedBox(width: 8), Text('Focus')],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.shield, size: 16), SizedBox(width: 8), Text('Block Apps')],
                ),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildTimerScrollContent(),
                AppBlockerList(
                  appsToBlock: _appsToBlock,
                  isTimerRunning: widget.isTimerRunning,
                  onAppToggled: _handleAppToggled,
                  onBlockAll: _handleBlockAll,
                  onAllowAll: _handleAllowAll,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
