import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/app_settings.dart';
import '../models/focus_session.dart';
import '../models/project.dart';
import '../models/streak_data.dart';
import '../models/task.dart';

class SyncSnapshot {
  final AppSettings settings;
  final List<Project> projects;
  final List<Task> tasks;
  final List<FocusSession> sessions;
  final StreakData streakData;

  SyncSnapshot({
    required this.settings,
    required this.projects,
    required this.tasks,
    required this.sessions,
    required this.streakData,
  });
}

class SyncService extends ChangeNotifier {
  static final SyncService instance = SyncService._internal();
  SyncService._internal();

  bool _isInitialized = false;
  bool _isSyncing = false;
  String? _lastError;
  DateTime? _lastSyncedAt;
  String _configuredUrl = '';
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _realtimeChannel;
  VoidCallback? _onRemoteChange;

  bool get isInitialized => _isInitialized;
  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String get configuredUrl => _configuredUrl;

  SupabaseClient? get _client => _isInitialized ? Supabase.instance.client : null;
  User? get currentUser => _client?.auth.currentUser;
  bool get isSignedIn => currentUser != null;

  void attachRemoteChangeListener(VoidCallback callback) {
    _onRemoteChange = callback;
  }

  @visibleForTesting
  static bool skipAutoInitialize = false;

  Future<bool> initialize({SupabaseConfig? overrideConfig}) async {
    if (skipAutoInitialize && overrideConfig == null) {
      return false;
    }
    final config = overrideConfig ?? await SupabaseConfig.load();
    if (!config.isConfigured) {
      _isInitialized = false;
      _configuredUrl = '';
      notifyListeners();
      return false;
    }

    // Already initialized against the same URL
    if (_isInitialized && _configuredUrl == config.url) {
      return true;
    }

    try {
      // Supabase.initialize can only run once per process; guard carefully.
      if (!_isInitialized) {
        await Supabase.initialize(
          url: config.url,
          publishableKey: config.anonKey,
        );
      }
      _configuredUrl = config.url;
      _isInitialized = true;
      _lastError = null;

      _authSub?.cancel();
      _authSub = _client!.auth.onAuthStateChange.listen((data) {
        if (data.session != null) {
          _subscribeRealtime();
          _onRemoteChange?.call();
        } else {
          _unsubscribeRealtime();
        }
        notifyListeners();
      });

      if (isSignedIn) {
        _subscribeRealtime();
      }
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'Supabase init failed: $e';
      debugPrint(_lastError);
      notifyListeners();
      return false;
    }
  }

  Future<void> configureAndInitialize({
    required String url,
    required String anonKey,
  }) async {
    final cleanUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    final cleanKey = anonKey.trim();
    if (cleanUrl.isEmpty || cleanKey.isEmpty) {
      throw const FormatException('Please enter both Supabase URL and Anon Key.');
    }
    if (!cleanUrl.startsWith('https://') && !cleanUrl.startsWith('http://')) {
      throw const FormatException('Supabase URL must start with https://');
    }

    final wasDifferent = _isInitialized && _configuredUrl != cleanUrl;
    await SupabaseConfig.save(url: cleanUrl, anonKey: cleanKey);
    if (wasDifferent) {
      _lastError = 'Saved new Supabase URL. Please restart the app to apply.';
      notifyListeners();
      return;
    }
    await initialize(overrideConfig: SupabaseConfig(url: cleanUrl, anonKey: cleanKey));
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured yet.');
    _lastError = null;
    try {
      await client.auth.signInWithPassword(email: email.trim(), password: password);
      notifyListeners();
    } catch (e) {
      _lastError = _friendlyAuthError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured yet.');
    _lastError = null;
    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: kIsWeb ? null : SupabaseConfig.androidRedirectUri,
      );
      notifyListeners();
      return response.session != null;
    } catch (e) {
      _lastError = _friendlyAuthError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured yet.');
    _lastError = null;
    try {
      await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : SupabaseConfig.androidRedirectUri,
      );
    } catch (e) {
      _lastError = _friendlyAuthError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    _unsubscribeRealtime();
    await client.auth.signOut();
    _lastSyncedAt = null;
    _lastError = null;
    notifyListeners();
  }

  String _friendlyAuthError(Object e) {
    if (e is AuthException) return e.message;
    return e.toString();
  }

  void _subscribeRealtime() {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;

    _unsubscribeRealtime();
    _realtimeChannel = client.channel('flowstate_sync_${user.id}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'focus_sessions',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: user.id,
        ),
        callback: (_) => _onRemoteChange?.call(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'profiles',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: user.id,
        ),
        callback: (_) => _onRemoteChange?.call(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'tasks',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: user.id,
        ),
        callback: (_) => _onRemoteChange?.call(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'projects',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: user.id,
        ),
        callback: (_) => _onRemoteChange?.call(),
      )
      ..subscribe();
  }

  void _unsubscribeRealtime() {
    if (_realtimeChannel != null && _client != null) {
      _client!.removeChannel(_realtimeChannel!);
      _realtimeChannel = null;
    }
  }

  /// Performs a full merge sync: pushes local records, pulls remote records,
  /// merges sessions by ID (so no planted tree is ever lost), unions unlocked
  /// tree species, and returns the merged snapshot to persist locally.
  Future<SyncSnapshot?> syncAll(SyncSnapshot local) async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null || _isSyncing) return null;

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      final userId = user.id;
      final nowIso = DateTime.now().toUtc().toIso8601String();

      // 1. Pull remote state first
      final remoteProfileRow = await client
          .from('profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      final remoteProjects = await client
          .from('projects')
          .select()
          .eq('user_id', userId)
          .eq('is_deleted', false);
      final remoteTasks = await client
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .eq('is_deleted', false);
      final remoteSessions = await client
          .from('focus_sessions')
          .select()
          .eq('user_id', userId);

      // 2. Merge sessions (union by ID — immutable historical events)
      final Map<String, FocusSession> mergedSessionMap = {
        for (final s in local.sessions) s.id: s,
      };
      for (final row in remoteSessions) {
        final s = _sessionFromRow(row);
        mergedSessionMap[s.id] = s;
      }
      final mergedSessions = mergedSessionMap.values.toList()
        ..sort((a, b) => a.completedAt.compareTo(b.completedAt));

      // 3. Merge projects (union by ID)
      final Map<String, Project> mergedProjectMap = {
        for (final p in local.projects) p.id: p,
      };
      for (final row in remoteProjects) {
        final p = _projectFromRow(row);
        mergedProjectMap.putIfAbsent(p.id, () => p);
      }
      final mergedProjects = mergedProjectMap.values.toList();

      // 4. Merge tasks (union by ID, preferring higher completedPomodoros or completed state)
      final Map<String, Task> mergedTaskMap = {
        for (final t in local.tasks) t.id: t,
      };
      for (final row in remoteTasks) {
        final rt = _taskFromRow(row);
        final lt = mergedTaskMap[rt.id];
        if (lt == null) {
          mergedTaskMap[rt.id] = rt;
        } else if (rt.timeSpentSeconds > lt.timeSpentSeconds ||
            (rt.isCompleted && !lt.isCompleted)) {
          mergedTaskMap[rt.id] = rt;
        }
      }
      final mergedTasks = mergedTaskMap.values.toList();

      // 5. Merge profile settings (union unlocked species, keep max coins & longest streak)
      final mergedUnlocked = <String>{
        ...local.settings.unlockedSpeciesIds,
        if (remoteProfileRow != null && remoteProfileRow['unlocked_species_ids'] != null)
          ...List<String>.from(remoteProfileRow['unlocked_species_ids'] as List),
      }.toList();

      final remoteCoins = (remoteProfileRow?['focus_coins'] as num?)?.toInt() ?? 0;
      final mergedCoins =
          local.settings.focusCoins >= remoteCoins ? local.settings.focusCoins : remoteCoins;

      final mergedSettings = local.settings.copyWith(
        unlockedSpeciesIds: mergedUnlocked,
        focusCoins: mergedCoins,
      );

      final mergedDates = <String>{
        ...local.streakData.activeDates,
        if (remoteProfileRow != null && remoteProfileRow['active_dates'] != null)
          ...List<String>.from(remoteProfileRow['active_dates'] as List),
      }.toList()
        ..sort();

      final remoteLongest = (remoteProfileRow?['longest_streak'] as num?)?.toInt() ?? 0;
      final mergedStreak = StreakData(
        currentStreak: local.streakData.currentStreak,
        longestStreak: local.streakData.longestStreak >= remoteLongest
            ? local.streakData.longestStreak
            : remoteLongest,
        activeDates: mergedDates,
      );

      // 6. Push merged state back to Supabase
      await client.from('profiles').upsert({
        'user_id': userId,
        'default_pomodoro_minutes': mergedSettings.defaultPomodoroMinutes,
        'short_break_minutes': mergedSettings.shortBreakMinutes,
        'long_break_minutes': mergedSettings.longBreakMinutes,
        'sessions_before_long_break': mergedSettings.sessionsBeforeLongBreak,
        'auto_start_breaks': mergedSettings.autoStartBreaks,
        'auto_start_focus': mergedSettings.autoStartFocus,
        'daily_goal_pomodoros': mergedSettings.dailyGoalPomodoros,
        'selected_tree_species_id': mergedSettings.selectedTreeSpeciesId,
        'unlocked_species_ids': mergedSettings.unlockedSpeciesIds,
        'focus_coins': mergedSettings.focusCoins,
        'current_streak': mergedStreak.currentStreak,
        'longest_streak': mergedStreak.longestStreak,
        'active_dates': mergedStreak.activeDates,
        'updated_at': nowIso,
      });

      if (mergedProjects.isNotEmpty) {
        await client.from('projects').upsert(
              mergedProjects
                  .map((p) => {
                        'user_id': userId,
                        'id': p.id,
                        'name': p.name,
                        'color': p.color.toARGB32(),
                        'is_deleted': false,
                        'updated_at': nowIso,
                      })
                  .toList(),
            );
      }

      if (mergedTasks.isNotEmpty) {
        await client.from('tasks').upsert(
              mergedTasks
                  .map((t) => {
                        'user_id': userId,
                        'id': t.id,
                        'project_id': t.projectId,
                        'title': t.title,
                        'duration_minutes': t.durationMinutes,
                        'priority': t.priority,
                        'due_date': t.dueDate?.toUtc().toIso8601String(),
                        'reminder_time': t.reminderTime,
                        'repeat_frequency': t.repeatFrequency,
                        'repeat_days': t.repeatDays,
                        'enable_notification': t.enableNotification,
                        'is_completed': t.isCompleted,
                        'completed_at': t.completedAt?.toUtc().toIso8601String(),
                        'time_spent_seconds': t.timeSpentSeconds,
                        'estimated_pomodoros': t.estimatedPomodoros,
                        'completed_pomodoros': t.completedPomodoros,
                        'interrupted_pomodoros': t.interruptedPomodoros,
                        'is_deleted': false,
                        'updated_at': nowIso,
                      })
                  .toList(),
            );
      }

      if (mergedSessions.isNotEmpty) {
        await client.from('focus_sessions').upsert(
              mergedSessions
                  .map((s) => {
                        'user_id': userId,
                        'id': s.id,
                        'task_id': s.taskId,
                        'task_title': s.taskTitle,
                        'project_id': s.projectId,
                        'duration_minutes': s.durationMinutes,
                        'started_at': s.startedAt.toUtc().toIso8601String(),
                        'completed_at': s.completedAt.toUtc().toIso8601String(),
                        'tree_species_id': s.treeSpeciesId,
                        'is_completed': s.isCompleted,
                        'coins_earned': s.coinsEarned,
                        'source': kIsWeb ? 'web' : 'android',
                        'updated_at': nowIso,
                      })
                  .toList(),
            );
      }

      _lastSyncedAt = DateTime.now();
      return SyncSnapshot(
        settings: mergedSettings,
        projects: mergedProjects,
        tasks: mergedTasks,
        sessions: mergedSessions,
        streakData: mergedStreak,
      );
    } catch (e) {
      _lastError = 'Sync failed: $e';
      debugPrint(_lastError);
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> pushActiveTimer({
    required bool isRunning,
    required String mode,
    required int totalSeconds,
    required int secondsLeft,
    DateTime? targetEndTime,
    DateTime? startedAt,
    String? taskId,
    String? taskTitle,
    required String treeSpeciesId,
  }) async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('active_timer').upsert({
        'user_id': user.id,
        'is_running': isRunning,
        'mode': mode,
        'total_seconds': totalSeconds,
        'seconds_left': secondsLeft,
        'target_end_time': targetEndTime?.toUtc().toIso8601String(),
        'started_at': startedAt?.toUtc().toIso8601String(),
        'task_id': taskId,
        'task_title': taskTitle,
        'tree_species_id': treeSpeciesId,
        'source': kIsWeb ? 'web' : 'android',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Active timer push failed: $e');
    }
  }

  Future<void> markTaskDeleted(String taskId) async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('tasks').update({
        'is_deleted': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id).eq('id', taskId);
    } catch (e) {
      debugPrint('Task delete sync failed: $e');
    }
  }

  Future<void> markProjectDeleted(String projectId) async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('projects').update({
        'is_deleted': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id).eq('id', projectId);
    } catch (e) {
      debugPrint('Project delete sync failed: $e');
    }
  }

  Project _projectFromRow(Map<String, dynamic> row) {
    return Project.fromJson({
      'id': row['id'],
      'name': row['name'],
      'color': row['color'],
    });
  }

  Task _taskFromRow(Map<String, dynamic> row) {
    return Task.fromJson({
      'id': row['id'],
      'projectId': row['project_id'] ?? '',
      'title': row['title'],
      'durationMinutes': row['duration_minutes'] ?? 25,
      'priority': row['priority'] ?? 'Medium',
      'dueDate': row['due_date'],
      'reminderTime': row['reminder_time'],
      'repeatFrequency': row['repeat_frequency'] ?? 'Never',
      'repeatDays': row['repeat_days'],
      'enableNotification': row['enable_notification'] ?? true,
      'isCompleted': row['is_completed'] ?? false,
      'completedAt': row['completed_at'],
      'timeSpentSeconds': row['time_spent_seconds'] ?? 0,
      'estimatedPomodoros': row['estimated_pomodoros'] ?? 1,
      'completedPomodoros': row['completed_pomodoros'] ?? 0.0,
      'interruptedPomodoros': row['interrupted_pomodoros'] ?? 0,
    });
  }

  FocusSession _sessionFromRow(Map<String, dynamic> row) {
    return FocusSession.fromJson({
      'id': row['id'],
      'taskId': row['task_id'],
      'taskTitle': row['task_title'] ?? 'Deep Focus',
      'projectId': row['project_id'],
      'durationMinutes': row['duration_minutes'] ?? 25,
      'startedAt': row['started_at'],
      'completedAt': row['completed_at'],
      'treeSpeciesId': row['tree_species_id'] ?? 'pine',
      'isCompleted': row['is_completed'] ?? true,
      'coinsEarned': row['coins_earned'] ?? 0,
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _unsubscribeRealtime();
    super.dispose();
  }
}
