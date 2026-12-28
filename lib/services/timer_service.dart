import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'timer_foreground',
    'Focus Timer',
    description: 'This channel is used for the focus timer.',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'timer_foreground',
      initialNotificationTitle: 'Focus Timer Service',
      initialNotificationContent: 'Initializing...',
      foregroundServiceNotificationId: 888,
      foregroundServiceTypes: [AndroidForegroundType.specialUse],
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('launcher_icon');
  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);

  Timer? timer;
  int secondsLeft = 0;
  int totalSeconds = 25 * 60;
  DateTime? targetEndTime;
  DateTime? phaseStartedAt;
  String taskTitle = 'Focus Session';
  String focusTaskTitle = 'Focus Session';
  String mode = 'focus'; // 'focus' | 'shortBreak' | 'longBreak'
  int estimatedPomodoros = 1;
  double completedPomodoros = 0.0;
  int completedInCycle = 0;
  int sessionsBeforeLongBreak = 4;
  int focusMinutes = 25;
  int shortBreakMinutes = 5;
  int longBreakMinutes = 15;
  bool autoStartBreaks = false;
  bool autoStartFocus = false;

  service.on('stopService').listen((event) {
    timer?.cancel();
    service.stopSelf();
  });

  service.on('updateAutoStart').listen((event) {
    if (event == null) return;
    if (event.containsKey('autoStartBreaks')) {
      autoStartBreaks = (event['autoStartBreaks'] as bool?) ?? autoStartBreaks;
    }
    if (event.containsKey('autoStartFocus')) {
      autoStartFocus = (event['autoStartFocus'] as bool?) ?? autoStartFocus;
    }
  });

  service.on('startTimer').listen((event) async {
    final payload = event ?? {};

    mode = (payload['mode'] as String?) ??
        (((payload['isBreak'] as bool?) ?? false) ? 'shortBreak' : 'focus');
    taskTitle = (payload['taskTitle'] as String?) ?? 'Focus Session';
    if (mode == 'focus') {
      focusTaskTitle = taskTitle;
    } else if (payload.containsKey('focusTaskTitle')) {
      focusTaskTitle = (payload['focusTaskTitle'] as String?) ?? focusTaskTitle;
    }
    estimatedPomodoros = (payload['estimatedPomodoros'] as num?)?.toInt() ?? 1;
    completedPomodoros = (payload['completedPomodoros'] as num?)?.toDouble() ?? 0.0;
    completedInCycle = (payload['completedInCycle'] as num?)?.toInt() ?? completedInCycle;
    sessionsBeforeLongBreak =
        (payload['sessionsBeforeLongBreak'] as num?)?.toInt() ?? sessionsBeforeLongBreak;
    focusMinutes = (payload['focusMinutes'] as num?)?.toInt() ?? focusMinutes;
    shortBreakMinutes = (payload['shortBreakMinutes'] as num?)?.toInt() ?? shortBreakMinutes;
    longBreakMinutes = (payload['longBreakMinutes'] as num?)?.toInt() ?? longBreakMinutes;
    autoStartBreaks = (payload['autoStartBreaks'] as bool?) ?? autoStartBreaks;
    autoStartFocus = (payload['autoStartFocus'] as bool?) ?? autoStartFocus;

    if (payload.containsKey('targetEndTimeMs')) {
      targetEndTime = DateTime.fromMillisecondsSinceEpoch(payload['targetEndTimeMs'] as int);
      secondsLeft = targetEndTime!.difference(DateTime.now()).inSeconds;
      totalSeconds = (payload['sessionDurationSeconds'] as num?)?.toInt() ?? secondsLeft;
    } else {
      secondsLeft = (payload['secondsLeft'] ?? payload['seconds'] ?? (25 * 60)) as int;
      totalSeconds = (payload['sessionDurationSeconds'] as num?)?.toInt() ?? secondsLeft;
      targetEndTime = DateTime.now().add(Duration(seconds: secondsLeft));
    }
    phaseStartedAt = DateTime.now();

    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (activeTimer) async {
      final now = DateTime.now();
      secondsLeft = targetEndTime!.difference(now).inSeconds;
      final isBreak = mode != 'focus';

      if (secondsLeft <= 0) {
        final finishedMode = mode;
        final finishedMinutes = (totalSeconds ~/ 60).clamp(1, 180);
        final finishedStartMs = phaseStartedAt?.millisecondsSinceEpoch ??
            now.subtract(Duration(seconds: totalSeconds)).millisecondsSinceEpoch;

        if (!isBreak) {
          completedPomodoros += 1.0;
          completedInCycle += 1;
        }

        // Trigger high-priority completion alert
        const AndroidNotificationChannel completionChannel = AndroidNotificationChannel(
          'timer_completion',
          'Timer Completion Alerts',
          importance: Importance.high,
        );

        await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(completionChannel);

        final willAutoStartNext = (!isBreak && autoStartBreaks) || (isBreak && autoStartFocus);
        String nextMode = 'focus';
        int nextSeconds = focusMinutes * 60;
        String nextTitle = focusTaskTitle;

        if (!isBreak) {
          final isLong = completedInCycle % sessionsBeforeLongBreak == 0;
          nextMode = isLong ? 'longBreak' : 'shortBreak';
          nextSeconds = (isLong ? longBreakMinutes : shortBreakMinutes) * 60;
          nextTitle = isLong ? 'Long Break' : 'Short Break';
        }

        flutterLocalNotificationsPlugin.show(
          id: 889,
          title: isBreak ? 'Break Complete!' : 'Focus Session Complete!',
          body: isBreak
              ? (willAutoStartNext
                  ? 'Next focus session started automatically!'
                  : 'Ready to plant your next focus tree?')
              : (willAutoStartNext
                  ? 'You grew a tree for "$taskTitle". $nextTitle started!'
                  : 'You grew a tree for "$taskTitle". Time for a break!'),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'timer_completion',
              'Timer Completion Alerts',
              importance: Importance.high,
              priority: Priority.high,
              icon: 'launcher_icon',
            ),
          ),
        );

        service.invoke('timerCompleted', {
          'completedMode': finishedMode,
          'plannedMinutes': finishedMinutes,
          'startedAtMs': finishedStartMs,
          'completedPomodoros': completedPomodoros,
          'completedInCycle': completedInCycle,
          'autoStartedNext': willAutoStartNext,
          'nextMode': nextMode,
          'nextTotalSeconds': nextSeconds,
        });

        if (willAutoStartNext) {
          mode = nextMode;
          totalSeconds = nextSeconds;
          secondsLeft = nextSeconds;
          taskTitle = nextTitle;
          phaseStartedAt = DateTime.now();
          targetEndTime = DateTime.now().add(Duration(seconds: nextSeconds));
          service.invoke('phaseChanged', {
            'mode': mode,
            'totalSeconds': totalSeconds,
            'secondsLeft': secondsLeft,
            'completedInCycle': completedInCycle,
            'startedAtMs': phaseStartedAt!.millisecondsSinceEpoch,
          });
          return;
        }

        activeTimer.cancel();
        return;
      }

      final m = (secondsLeft.abs() ~/ 60).toString().padLeft(2, '0');
      final s = (secondsLeft.abs() % 60).toString().padLeft(2, '0');
      final timeString = '$m:$s';

      final pomodoroLabel = completedPomodoros == completedPomodoros.toInt()
          ? completedPomodoros.toInt().toString()
          : completedPomodoros.toStringAsFixed(1);

      flutterLocalNotificationsPlugin.show(
        id: 888,
        title: isBreak ? taskTitle : 'Focus: $taskTitle',
        body: isBreak
            ? 'Break remaining: $timeString'
            : 'Time left: $timeString | Sessions: $pomodoroLabel/$estimatedPomodoros',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'timer_foreground',
            'Focus Timer',
            icon: 'launcher_icon',
            ongoing: true,
          ),
        ),
      );

      service.invoke('update', {
        'secondsLeft': secondsLeft,
        'mode': mode,
        'completedPomodoros': completedPomodoros,
        'completedInCycle': completedInCycle,
        'isOvertime': false,
      });
    });
  });

  service.on('pauseTimer').listen((event) {
    timer?.cancel();
  });
}
