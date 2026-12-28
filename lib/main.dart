import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'services/notification_service.dart';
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

  try {
    await NotificationService.instance.initialize();
  } catch (e, stack) {
    debugPrint('Notification initialization failed: $e\n$stack');
  }

  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await initializeService();
    } catch (e, stack) {
      debugPrint('Background timer service initialization failed: $e\n$stack');
    }
  }
}
