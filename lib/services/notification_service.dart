import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/task.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _reminderChannelId = 'task_reminders';
  static const String _reminderChannelName = 'Task Reminders';
  static const String _reminderChannelDesc =
      'Scheduled daily, weekly, and monthly focus task reminders.';

  bool get _isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isLinux);

  Future<void> initialize() async {
    if (_initialized || !_isSupported) return;

    tz_data.initializeTimeZones();
    _configureLocalTimezone();

    const androidSettings = AndroidInitializationSettings('launcher_icon');
    const linuxSettings = LinuxInitializationSettings(defaultActionName: 'Open FlowState');
    const initSettings = InitializationSettings(
      android: androidSettings,
      linux: linuxSettings,
    );

    await _plugin.initialize(settings: initSettings);

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _reminderChannelId,
          _reminderChannelName,
          description: _reminderChannelDesc,
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  /// Picks a timezone database location matching the device's current UTC offset
  /// so wall-clock repeating reminders fire at the expected local hour/minute.
  void _configureLocalTimezone() {
    try {
      final now = DateTime.now();
      final localOffset = now.timeZoneOffset;
      tz.Location? matched;
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (tz.TZDateTime.now(loc).timeZoneOffset == localOffset) {
          matched = loc;
          // Prefer common non-Etc canonical zones when available
          if (!loc.name.startsWith('Etc/')) break;
        }
      }
      if (matched != null) {
        tz.setLocalLocation(matched);
      }
    } catch (e) {
      debugPrint('Timezone config fallback to UTC: $e');
    }
  }

  Future<bool> requestPermissionIfNeeded() async {
    if (!_isSupported || !Platform.isAndroid) return true;
    try {
      if (!_initialized) await initialize();
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Parses `"14:30"`, `"9:05"`, `"2:30 PM"`, `"09:05 AM"` into `(hour, minute)`.
  static ({int hour, int minute})? parseReminderTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final cleaned = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*(AM|PM))?$').firstMatch(cleaned);
    if (match == null) return null;

    var hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    final period = match.group(3);
    if (hour == null || minute == null || minute < 0 || minute > 59) return null;

    if (period != null) {
      if (hour < 1 || hour > 12) return null;
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
    } else if (hour < 0 || hour > 23) {
      return null;
    }

    return (hour: hour, minute: minute);
  }

  /// Deterministic notification ID range for a task (reserves 7 slots for weekly days).
  int _baseIdForTask(String taskId) {
    // Keep IDs positive and well away from foreground service IDs (888, 889).
    final hash = taskId.hashCode & 0x0FFFFFFF;
    return 10000 + (hash % 200000) * 10;
  }

  Future<void> cancelTaskReminders(String taskId) async {
    if (!_isSupported || !Platform.isAndroid && !Platform.isIOS) return;
    try {
      if (!_initialized) await initialize();
      final baseId = _baseIdForTask(taskId);
      for (int i = 0; i < 8; i++) {
        await _plugin.cancel(id: baseId + i);
      }
    } catch (e) {
      debugPrint('Failed to cancel reminders for $taskId: $e');
    }
  }

  Future<void> scheduleTaskReminder(Task task, {bool globalNotificationsEnabled = true}) async {
    if (!_isSupported || (!Platform.isAndroid && !Platform.isIOS)) return;
    if (!_initialized) await initialize();

    // Always clear previous slots for this task before rescheduling
    await cancelTaskReminders(task.id);

    if (!globalNotificationsEnabled || !task.enableNotification || task.isCompleted) {
      return;
    }

    final parsed = parseReminderTime(task.reminderTime);
    if (parsed == null) return;

    await requestPermissionIfNeeded();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        _reminderChannelName,
        channelDescription: _reminderChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'launcher_icon',
      ),
    );

    final baseId = _baseIdForTask(task.id);
    final now = tz.TZDateTime.now(tz.local);

    switch (task.repeatFrequency) {
      case 'Daily':
        var scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          parsed.hour,
          parsed.minute,
        );
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        await _zonedScheduleWithFallback(
          id: baseId,
          title: 'Daily Focus Reminder',
          body: task.title,
          scheduledDate: scheduled,
          details: details,
          match: DateTimeComponents.time,
        );
        break;

      case 'Weekly':
        const dayMap = {
          'Mon': DateTime.monday,
          'Tue': DateTime.tuesday,
          'Wed': DateTime.wednesday,
          'Thu': DateTime.thursday,
          'Fri': DateTime.friday,
          'Sat': DateTime.saturday,
          'Sun': DateTime.sunday,
        };
        final weekdays = (task.repeatDays ?? [])
            .map((d) => dayMap[d])
            .whereType<int>()
            .toSet()
            .toList();
        if (weekdays.isEmpty) {
          weekdays.add(task.dueDate?.weekday ?? now.weekday);
        }

        for (int i = 0; i < weekdays.length && i < 7; i++) {
          final targetWeekday = weekdays[i];
          var scheduled = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day,
            parsed.hour,
            parsed.minute,
          );
          while (scheduled.weekday != targetWeekday || !scheduled.isAfter(now)) {
            scheduled = scheduled.add(const Duration(days: 1));
          }
          await _zonedScheduleWithFallback(
            id: baseId + i,
            title: 'Weekly Focus Reminder',
            body: task.title,
            scheduledDate: scheduled,
            details: details,
            match: DateTimeComponents.dayOfWeekAndTime,
          );
        }
        break;

      case 'Monthly':
        final targetDay = task.dueDate?.day ?? now.day;
        var scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          targetDay.clamp(1, 28),
          parsed.hour,
          parsed.minute,
        );
        if (!scheduled.isAfter(now)) {
          final nextMonth = now.month == 12 ? 1 : now.month + 1;
          final nextYear = now.month == 12 ? now.year + 1 : now.year;
          scheduled = tz.TZDateTime(
            tz.local,
            nextYear,
            nextMonth,
            targetDay.clamp(1, 28),
            parsed.hour,
            parsed.minute,
          );
        }
        await _zonedScheduleWithFallback(
          id: baseId,
          title: 'Monthly Focus Reminder',
          body: task.title,
          scheduledDate: scheduled,
          details: details,
          match: DateTimeComponents.dayOfMonthAndTime,
        );
        break;

      case 'Never':
      default:
        final due = task.dueDate;
        var scheduled = tz.TZDateTime(
          tz.local,
          due?.year ?? now.year,
          due?.month ?? now.month,
          due?.day ?? now.day,
          parsed.hour,
          parsed.minute,
        );
        if (due == null && !scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        if (scheduled.isAfter(now)) {
          await _zonedScheduleWithFallback(
            id: baseId,
            title: 'Focus Reminder',
            body: task.title,
            scheduledDate: scheduled,
            details: details,
          );
        }
        break;
    }
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    DateTimeComponents? match,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: match,
      );
    } catch (e) {
      debugPrint('Exact alarm unavailable, falling back to inexact: $e');
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: match,
        );
      } catch (inner) {
        debugPrint('Failed to schedule reminder notification: $inner');
      }
    }
  }

  Future<void> rescheduleAllTasks(
    List<Task> tasks, {
    required bool globalNotificationsEnabled,
  }) async {
    if (!_isSupported || (!Platform.isAndroid && !Platform.isIOS)) return;
    if (!_initialized) await initialize();
    for (final task in tasks) {
      if (task.reminderTime != null && task.reminderTime!.isNotEmpty) {
        await scheduleTaskReminder(
          task,
          globalNotificationsEnabled: globalNotificationsEnabled,
        );
      }
    }
  }
}
