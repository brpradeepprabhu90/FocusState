import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../controllers/app_controller.dart';
import '../services/app_blocker_service.dart';
import '../widgets/settings_modal.dart';
import '../widgets/tree_species_picker_sheet.dart';
import 'permission_onboarding_dialog.dart';
import 'stats_tab.dart';
import 'tasks_tab.dart';
import 'timer_tab.dart';

class MainHomeScreen extends StatefulWidget {
  final ThemeMode currentThemeMode;
  final Function(ThemeMode) onThemeChanged;
  final Future<void> Function()? onReloadThemeMode;

  const MainHomeScreen({
    super.key,
    required this.currentThemeMode,
    required this.onThemeChanged,
    this.onReloadThemeMode,
  });

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.init().then((_) {
      if (!mounted) return;
      if (AppBlockerService.isSupportedPlatform) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            PermissionOnboardingDialog.showIfNeeded(context);
          }
        });
      }
    });
  }

  void _showSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SettingsModal(
        settings: _controller.settings,
        currentThemeMode: widget.currentThemeMode,
        onThemeChanged: widget.onThemeChanged,
        onRequestBackgroundUsage: () async {
          final success = await _controller.requestBackgroundUsage();
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.battery_charging_full, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Requested background battery optimization exemption.'),
                  ],
                ),
              ),
            );
          }
        },
        onSaveSettings: _controller.updateSettings,
        onDataRestored: () async {
          await _controller.reloadFromStorage();
          await widget.onReloadThemeMode?.call();
        },
        onSyncNow: _controller.syncNow,
      ),
    );
  }

  void _showSpeciesPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (_, _) => TreeSpeciesPickerSheet(
          selectedSpeciesId: _controller.settings.selectedTreeSpeciesId,
          unlockedSpeciesIds: _controller.settings.unlockedSpeciesIds,
          focusCoins: _controller.settings.focusCoins,
          onSelectSpecies: _controller.selectTreeSpecies,
          onUnlockSpecies: _controller.unlockTreeSpecies,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (!_controller.isInitialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final screens = [
          TasksAndRemindersTab(
            projects: _controller.projects,
            tasks: _controller.tasks,
            sessions: _controller.sessions,
            activeTask: _controller.activeTask,
            isTimerRunning: _controller.isTimerRunning,
            defaultPomodoroMinutes: _controller.settings.defaultPomodoroMinutes,
            onToggleTaskTimer: _controller.toggleTaskTimer,
            onSetTaskCompleted: (task, completed) {
              final spawnedNext = _controller.setTaskCompleted(task, completed);
              final message = completed
                  ? (spawnedNext
                      ? 'Task completed! Next ${task.repeatFrequency.toLowerCase()} occurrence scheduled.'
                      : 'Task "${task.title}" completed!')
                  : 'Task "${task.title}" moved back to active.';
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(
                        completed ? Icons.check_circle : Icons.restore,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(message)),
                    ],
                  ),
                  backgroundColor:
                      completed ? AppConstants.primaryForestDark : AppConstants.accentTeal,
                ),
              );
            },
            onDeleteTask: _controller.deleteTask,
            onAddTask: _controller.addNewTask,
            onUpdateTask: _controller.updateTask,
            onAddProject: _controller.addNewProject,
            onUpdateProject: _controller.updateProject,
            onDeleteProject: _controller.deleteProject,
            onQuickStartFocus: () {
              if (!_controller.isTimerRunning) {
                if (_controller.tasks.isNotEmpty && _controller.activeTask == null) {
                  final pending = _controller.tasks.where((t) => !t.isCompleted).firstOrNull;
                  if (pending != null) {
                    _controller.selectTaskForFocus(pending);
                  }
                }
                _controller.resumeTimer();
              }
              _controller.setTabIndex(1);
            },
          ),
          TimerTab(
            activeTask: _controller.activeTask,
            isTimerRunning: _controller.isTimerRunning,
            settings: _controller.settings,
            onPauseTimer: _controller.pauseTimer,
            onResumeTimer: _controller.resumeTimer,
            onSelectTaskPrompt: () => _controller.setTabIndex(0),
            onClearActiveTask: () => _controller.selectTaskForFocus(null),
            onCompleteActiveTask: _controller.completeActiveTask,
            onOpenSpeciesPicker: _showSpeciesPicker,
            onSessionCompleted: (durationMins, startedAt) {
              final session = _controller.recordCompletedSession(
                durationMinutes: durationMins,
                startedAt: startedAt,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.park, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tree grown! +${session.coinsEarned} coins earned.',
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: AppConstants.primaryForestDark,
                  ),
                );
              }
            },
            onSessionAbandoned: (elapsedSecs, plannedMins, startedAt) {
              _controller.recordWitheredSession(
                elapsedSeconds: elapsedSecs,
                plannedMinutes: plannedMins,
                startedAt: startedAt,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Session ended early. A withered tree was added to your forest.'),
                    backgroundColor: AppConstants.witheredBrown,
                  ),
                );
              }
            },
          ),
          StatsProgressTab(
            projects: _controller.projects,
            tasks: _controller.tasks,
            sessions: _controller.sessions,
            settings: _controller.settings,
            streakData: _controller.streakData,
            onUpdateDailyGoal: _controller.updateDailyGoal,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.park, color: AppConstants.primaryForest, size: 26),
                SizedBox(width: 8),
                Text(
                  AppConstants.appName,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 21),
                ),
              ],
            ),
            elevation: 0,
            actions: [
              // Coin balance chip (Forest reward loop)
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _showSpeciesPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppConstants.warningAmber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on, size: 16, color: AppConstants.warningAmber),
                      const SizedBox(width: 4),
                      Text(
                        '${_controller.settings.focusCoins}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppConstants.warningAmber,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                onPressed: () {
                  widget.onThemeChanged(isDark ? ThemeMode.light : ThemeMode.dark);
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Settings',
                onPressed: _showSettingsModal,
              ),
            ],
          ),
          body: IndexedStack(
            index: _controller.selectedTabIndex,
            children: screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _controller.selectedTabIndex,
            onDestinationSelected: _controller.setTabIndex,
            indicatorColor: AppConstants.primaryForest.withValues(alpha: 0.22),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.check_circle_outline),
                selectedIcon: Icon(Icons.check_circle, color: AppConstants.primaryForest),
                label: 'Tasks',
              ),
              NavigationDestination(
                icon: Icon(Icons.park_outlined),
                selectedIcon: Icon(Icons.park, color: AppConstants.primaryForest),
                label: 'Focus',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.forest, color: AppConstants.primaryForest),
                label: 'Forest',
              ),
            ],
          ),
        );
      },
    );
  }
}
