import 'package:flutter/material.dart';
import 'constants/app_constants.dart';
import 'services/storage_service.dart';
import 'views/home_screen.dart';

class FlowStateApp extends StatefulWidget {
  const FlowStateApp({super.key});

  @override
  State<FlowStateApp> createState() => _FlowStateAppState();
}

class _FlowStateAppState extends State<FlowStateApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    final mode = await _storageService.loadThemeMode();
    if (mounted) {
      setState(() {
        _themeMode = mode;
      });
    }
  }

  void _updateThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
    _storageService.saveThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppConstants.lightBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.lightBackground,
          surfaceTintColor: Colors.transparent,
        ),
        colorScheme: const ColorScheme.light(
          primary: AppConstants.primaryForestDark,
          secondary: AppConstants.accentTeal,
          surface: AppConstants.lightSurface,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryForestDark,
            foregroundColor: Colors.white,
          ),
        ),
        cardColor: AppConstants.lightSurface,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppConstants.darkBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.darkBackground,
          surfaceTintColor: Colors.transparent,
        ),
        colorScheme: const ColorScheme.dark(
          primary: AppConstants.primaryForest,
          secondary: AppConstants.accentTeal,
          surface: AppConstants.darkSurface,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryForestDark,
            foregroundColor: Colors.white,
          ),
        ),
        cardColor: AppConstants.darkSurface,
        useMaterial3: true,
      ),
      home: MainHomeScreen(
        currentThemeMode: _themeMode,
        onThemeChanged: _updateThemeMode,
        onReloadThemeMode: _loadThemeMode,
      ),
    );
  }
}
