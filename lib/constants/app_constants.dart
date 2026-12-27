import 'package:flutter/material.dart';
import '../models/app_info.dart';

class AppConstants {
  // Application Info
  static const String appName = 'FlowState';
  static const String blockerMethodChannel = 'com.flowstate/app_blocker';

  // Forest + Focus To-Do Palette
  static const Color primaryForest = Color(0xFF10B981);
  static const Color primaryForestDark = Color(0xFF059669);
  static const Color primaryIndigo = Color(0xFF6366F1);
  static const Color primaryLightIndigo = Color(0xFF4F46E5);
  static const Color accentIndigoSoft = Color(0xFF818CF8);
  static const Color accentEmerald = Color(0xFF10B981);
  static const Color accentTeal = Color(0xFF14B8A6);
  static const Color accentSky = Color(0xFF38BDF8);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFEF4444);
  static const Color witheredBrown = Color(0xFF78716C);

  static const Color darkBackground = Color(0xFF0B141A);
  static const Color darkSurface = Color(0xFF15222B);
  static const Color darkSurfaceAlt = Color(0xFF1E2F3A);

  static const Color lightBackground = Color(0xFFF4F7F5);
  static const Color lightSurface = Colors.white;
  static const Color lightSurfaceAlt = Color(0xFFEAF2EE);

  // Options & Dropdowns
  static const List<String> repeatOptions = ['Never', 'Daily', 'Weekly', 'Monthly'];
  static const List<String> priorityOptions = ['High', 'Medium', 'Low'];
  static const List<int> focusDurationPresets = [15, 25, 45, 60];

  static Color priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return errorRed;
      case 'Medium':
        return warningAmber;
      case 'Low':
      default:
        return accentEmerald;
    }
  }

  // Default Apps List for Blocker (Android)
  static final List<AppInfo> defaultAppsToBlock = [
    AppInfo(name: 'Instagram', packageName: 'com.instagram.android', icon: Icons.camera_alt),
    AppInfo(name: 'YouTube', packageName: 'com.google.android.youtube', icon: Icons.play_circle_fill),
    AppInfo(name: 'TikTok', packageName: 'com.zhiliaoapp.musically', icon: Icons.music_note),
    AppInfo(name: 'Facebook', packageName: 'com.facebook.katana', icon: Icons.facebook),
    AppInfo(name: 'Twitter / X', packageName: 'com.twitter.android', icon: Icons.alternate_email),
    AppInfo(name: 'Reddit', packageName: 'com.reddit.frontpage', icon: Icons.forum),
    AppInfo(name: 'Chrome / Web', packageName: 'com.android.chrome', icon: Icons.public),
  ];
}
