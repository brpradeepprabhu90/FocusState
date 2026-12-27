import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'app.dart';
import 'services/timer_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Render the Flutter UI immediately so the native splash screen is dismissed
  // without blocking on platform plugins or permission dialogs.
  runApp(const FlowStateApp());

  unawaited(_initializePlatformServices());
}

Future<void> _initializePlatformServices() async {
  if (kIsWeb) return;

  if (Platform.isAndroid || Platform.isLinux) {
    try {
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      const initializationSettingsAndroid = AndroidInitializationSettings('launcher_icon');
      const initializationSettingsLinux =
          LinuxInitializationSettings(defaultActionName: 'Open notification');
      const initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        linux: initializationSettingsLinux,
      );
      await flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);
    } catch (e, stack) {
      debugPrint('Notification initialization failed: $e\n$stack');
    }
  }

  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await initializeService();
    } catch (e, stack) {
      debugPrint('Background timer service initialization failed: $e\n$stack');
    }
  }
}
