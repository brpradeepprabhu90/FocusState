import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/focus_session.dart';
import '../models/project.dart';
import '../models/streak_data.dart';
import '../models/task.dart';
import '../models/tree_species.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  static const _channel = MethodChannel(AppConstants.blockerMethodChannel);
  final StorageService _storageService = StorageService();

  AppSettings settings = AppSettings();
  List<Project> projects = [];
  List<Task> tasks = [];
  List<FocusSession> sessions = [];
  StreakData streakData = StreakData();

  Task? activeTask;
  bool isTimerRunning = false;
  int selectedTabIndex = 1; // Open right onto the Focus Timer & Growing Tree!

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    settings = await _storageService.loadSettings();
    projects = await _storageService.loadProjects();
    tasks = await _storageService.loadTasks();
    sessions = await _storageService.loadSessions();
    streakData = await _storageService.loadStreakData();

    // Seed a helpful starter project on first launch if completely empty
    if (projects.isEmpty && tasks.isEmpty) {
      projects = [
        Project(id: 'proj_work', name: 'Deep Work', color: AppConstants.primaryForest),
        Project(id: 'proj_study', name: 'Study', color: AppConstants.primaryIndigo),
        Project(id: 'proj_personal', name: 'Personal', color: AppConstants.warningAmber),
      ];
      await _storageService.saveProjects(projects);
    }

    recalculateStreak();
    _isInitialized = true;
    notifyListeners();
  }

  String _formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void recalculateStreak() {
    final now = DateTime.now();
    final todayKey = _formatDateKey(now);

    // Count completed sessions per day from real FocusSession records
    final Map<String, int> sessionsByDay = {};
    for (final s in sessions) {
      if (!s.isCompleted) continue;
      final key = _formatDateKey(s.completedAt);
      sessionsByDay[key] = (sessionsByDay[key] ?? 0) + 1;
    }

    final dates = List<String>.from(streakData.activeDates);
    final todayCount = sessionsByDay[todayKey] ?? 0;
    if (todayCount >= settings.dailyGoalPomodoros && !dates.contains(todayKey)) {
      dates.add(todayKey);
    }

    // Also include any past day in sessions that met the goal
    for (final entry in sessionsByDay.entries) {
      if (entry.value >= settings.dailyGoalPomodoros && !dates.contains(entry.key)) {
        dates.add(entry.key);
      }
    }

    dates.sort();
    int current = 0;
    int longest = streakData.longestStreak;

    if (dates.isNotEmpty) {
      final dateObjects = dates.map((d) => DateTime.parse(d)).toList();
      int streak = 1;
      int maxStreak = 1;

      for (int i = 1; i < dateObjects.length; i++) {
        final diff = dateObjects[i].difference(dateObjects[i - 1]).inDays;
        if (diff == 1) {
          streak++;
        } else if (diff > 1) {
          streak = 1;
        }
        if (streak > maxStreak) maxStreak = streak;
      }

      final latest = dateObjects.last;
      final daysFromNow = DateTime(now.year, now.month, now.day)
          .difference(DateTime(latest.year, latest.month, latest.day))
          .inDays;
      current = daysFromNow <= 1 ? streak : 0;
      if (maxStreak > longest) longest = maxStreak;
    }

    streakData = StreakData(
      currentStreak: current,
      longestStreak: longest,
      activeDates: dates,
    );
    _storageService.saveStreakData(streakData);
  }

  /// Records a completed Pomodoro session: plants a healthy tree, awards coins,
  /// increments the active task's pomodoro count (without auto-closing the task).
  FocusSession recordCompletedSession({
    required int durationMinutes,
    required DateTime startedAt,
  }) {
    final now = DateTime.now();
    final coinsEarned = durationMinutes.clamp(5, 120);
    final session = FocusSession(
      id: 'sess_${now.millisecondsSinceEpoch}',
      taskId: activeTask?.id,
      taskTitle: activeTask?.title ?? 'Deep Focus',
      projectId: activeTask?.projectId,
      durationMinutes: durationMinutes,
      startedAt: startedAt,
      completedAt: now,
      treeSpeciesId: settings.selectedTreeSpeciesId,
      isCompleted: true,
      coinsEarned: coinsEarned,
    );

    sessions.add(session);
    settings.focusCoins += coinsEarned;

    if (activeTask != null) {
      activeTask!.completedPomodoros =
          double.parse((activeTask!.completedPomodoros + 1.0).toStringAsFixed(1));
      activeTask!.timeSpentSeconds += durationMinutes * 60;
      _storageService.saveTasks(tasks);
    }

    _storageService.saveSessions(sessions);
    _storageService.saveSettings(settings);
    recalculateStreak();
    notifyListeners();
    return session;
  }

  /// Records an abandoned focus session: plants a withered tree in the forest.
  FocusSession recordWitheredSession({
    required int elapsedSeconds,
    required int plannedMinutes,
    required DateTime startedAt,
  }) {
    final now = DateTime.now();
    final session = FocusSession(
      id: 'sess_${now.millisecondsSinceEpoch}',
      taskId: activeTask?.id,
      taskTitle: activeTask?.title ?? 'Deep Focus',
      projectId: activeTask?.projectId,
      durationMinutes: (elapsedSeconds / 60).round().clamp(1, plannedMinutes),
      startedAt: startedAt,
      completedAt: now,
      treeSpeciesId: settings.selectedTreeSpeciesId,
      isCompleted: false,
      coinsEarned: 0,
    );

    sessions.add(session);
    if (activeTask != null) {
      activeTask!.interruptedPomodoros += 1;
      activeTask!.timeSpentSeconds += elapsedSeconds;
      _storageService.saveTasks(tasks);
    }

    _storageService.saveSessions(sessions);
    notifyListeners();
    return session;
  }

  void selectTreeSpecies(String speciesId) {
    if (!settings.unlockedSpeciesIds.contains(speciesId)) return;
    settings.selectedTreeSpeciesId = speciesId;
    saveSettings();
    notifyListeners();
  }

  bool unlockTreeSpecies(TreeSpecies species) {
    if (settings.unlockedSpeciesIds.contains(species.id)) return true;
    if (settings.focusCoins < species.costCoins) return false;

    settings.focusCoins -= species.costCoins;
    settings.unlockedSpeciesIds.add(species.id);
    settings.selectedTreeSpeciesId = species.id;
    saveSettings();
    notifyListeners();
    return true;
  }

  void updateDailyGoal(int newGoal) {
    settings.dailyGoalPomodoros = newGoal;
    saveSettings();
    recalculateStreak();
    notifyListeners();
  }

  Future<void> saveTasks() async {
    await _storageService.saveTasks(tasks);
    recalculateStreak();
  }

  Future<void> saveProjects() async {
    await _storageService.saveProjects(projects);
  }

  Future<void> saveSettings() async {
    await _storageService.saveSettings(settings);
  }

  void setTabIndex(int index) {
    selectedTabIndex = index;
    notifyListeners();
  }

  void updateSettings(AppSettings newSettings) {
    settings = newSettings;
    saveSettings();
    recalculateStreak();
    notifyListeners();
  }

  void selectTaskForFocus(Task? task) {
    activeTask = task;
    notifyListeners();
  }

  void toggleTaskTimer(Task task) {
    if (activeTask?.id == task.id && isTimerRunning) {
      isTimerRunning = false;
    } else {
      activeTask = task;
      isTimerRunning = true;
      selectedTabIndex = 1; // Jump to Focus Timer
    }
    notifyListeners();
  }

  void pauseTimer() {
    isTimerRunning = false;
    notifyListeners();
  }

  void resumeTimer() {
    isTimerRunning = true;
    notifyListeners();
  }

  void setTaskCompleted(Task task, bool completed) {
    task.isCompleted = completed;
    task.completedAt = completed ? DateTime.now() : null;
    if (completed && activeTask?.id == task.id) {
      activeTask = null;
      isTimerRunning = false;
    }
    saveTasks();
    notifyListeners();
  }

  void completeActiveTask() {
    if (activeTask != null) {
      setTaskCompleted(activeTask!, true);
    }
  }

  void addNewTask(Task newTask) {
    tasks.add(newTask);
    saveTasks();
    notifyListeners();
  }

  void updateTask(Task updatedTask) {
    final index = tasks.indexWhere((t) => t.id == updatedTask.id);
    if (index != -1) {
      tasks[index] = updatedTask;
      if (activeTask?.id == updatedTask.id) {
        activeTask = updatedTask;
      }
      saveTasks();
      notifyListeners();
    }
  }

  void deleteTask(String taskId) {
    tasks.removeWhere((t) => t.id == taskId);
    if (activeTask?.id == taskId) {
      activeTask = null;
      isTimerRunning = false;
    }
    saveTasks();
    notifyListeners();
  }

  void addNewProject(Project newProject) {
    projects.add(newProject);
    saveProjects();
    notifyListeners();
  }

  void updateProject(Project updatedProject) {
    final index = projects.indexWhere((p) => p.id == updatedProject.id);
    if (index != -1) {
      projects[index] = updatedProject;
      saveProjects();
      notifyListeners();
    }
  }

  void deleteProject(String projectId) {
    projects.removeWhere((p) => p.id == projectId);
    for (final task in tasks) {
      if (task.projectId == projectId) {
        task.projectId = '';
      }
    }
    saveProjects();
    saveTasks();
    notifyListeners();
  }

  void updateTaskElapsedSeconds(int deltaSeconds) {
    if (activeTask != null && deltaSeconds > 0) {
      activeTask!.timeSpentSeconds += deltaSeconds;
    }
  }

  Future<bool> requestBackgroundUsage() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
      return true;
    } catch (e) {
      debugPrint('Background usage request (Android only): $e');
      return false;
    }
  }
}
