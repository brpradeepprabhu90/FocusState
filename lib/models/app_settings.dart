class AppSettings {
  int defaultPomodoroMinutes;
  int shortBreakMinutes;
  int longBreakMinutes;
  int sessionsBeforeLongBreak;
  bool autoStartFocus; // Continuous Focus: automatically plant tree & start next session
  bool defaultAppBlockerEnabled;
  bool hapticFeedbackEnabled;
  bool notificationsEnabled;
  int dailyGoalPomodoros;
  String selectedTreeSpeciesId;
  List<String> unlockedSpeciesIds;
  int focusCoins;

  AppSettings({
    this.defaultPomodoroMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.sessionsBeforeLongBreak = 4,
    this.autoStartFocus = true,
    this.defaultAppBlockerEnabled = true,
    this.hapticFeedbackEnabled = true,
    this.notificationsEnabled = true,
    this.dailyGoalPomodoros = 4,
    this.selectedTreeSpeciesId = 'pine',
    List<String>? unlockedSpeciesIds,
    this.focusCoins = 0,
  }) : unlockedSpeciesIds = unlockedSpeciesIds ?? ['pine', 'oak'];

  AppSettings copyWith({
    int? defaultPomodoroMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    bool? autoStartFocus,
    bool? defaultAppBlockerEnabled,
    bool? hapticFeedbackEnabled,
    bool? notificationsEnabled,
    int? dailyGoalPomodoros,
    String? selectedTreeSpeciesId,
    List<String>? unlockedSpeciesIds,
    int? focusCoins,
  }) {
    return AppSettings(
      defaultPomodoroMinutes: defaultPomodoroMinutes ?? this.defaultPomodoroMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      sessionsBeforeLongBreak: sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak,
      autoStartFocus: autoStartFocus ?? this.autoStartFocus,
      defaultAppBlockerEnabled: defaultAppBlockerEnabled ?? this.defaultAppBlockerEnabled,
      hapticFeedbackEnabled: hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyGoalPomodoros: dailyGoalPomodoros ?? this.dailyGoalPomodoros,
      selectedTreeSpeciesId: selectedTreeSpeciesId ?? this.selectedTreeSpeciesId,
      unlockedSpeciesIds: unlockedSpeciesIds ?? List<String>.from(this.unlockedSpeciesIds),
      focusCoins: focusCoins ?? this.focusCoins,
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final unlocked = json['unlockedSpeciesIds'] != null
        ? List<String>.from(json['unlockedSpeciesIds'] as List)
        : ['pine', 'oak'];
    if (!unlocked.contains('pine')) unlocked.add('pine');
    if (!unlocked.contains('oak')) unlocked.add('oak');

    return AppSettings(
      defaultPomodoroMinutes: (json['defaultPomodoroMinutes'] as num?)?.toInt() ?? 25,
      shortBreakMinutes: (json['shortBreakMinutes'] as num?)?.toInt() ?? 5,
      longBreakMinutes: (json['longBreakMinutes'] as num?)?.toInt() ?? 15,
      sessionsBeforeLongBreak: (json['sessionsBeforeLongBreak'] as num?)?.toInt() ?? 4,
      autoStartFocus: (json['autoStartFocus'] as bool?) ?? true,
      defaultAppBlockerEnabled: (json['defaultAppBlockerEnabled'] as bool?) ?? true,
      hapticFeedbackEnabled: (json['hapticFeedbackEnabled'] as bool?) ?? true,
      notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
      dailyGoalPomodoros: (json['dailyGoalPomodoros'] as num?)?.toInt() ?? 4,
      selectedTreeSpeciesId: (json['selectedTreeSpeciesId'] as String?) ?? 'pine',
      unlockedSpeciesIds: unlocked,
      focusCoins: (json['focusCoins'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'defaultPomodoroMinutes': defaultPomodoroMinutes,
      'shortBreakMinutes': shortBreakMinutes,
      'longBreakMinutes': longBreakMinutes,
      'sessionsBeforeLongBreak': sessionsBeforeLongBreak,
      'autoStartFocus': autoStartFocus,
      'defaultAppBlockerEnabled': defaultAppBlockerEnabled,
      'hapticFeedbackEnabled': hapticFeedbackEnabled,
      'notificationsEnabled': notificationsEnabled,
      'dailyGoalPomodoros': dailyGoalPomodoros,
      'selectedTreeSpeciesId': selectedTreeSpeciesId,
      'unlockedSpeciesIds': unlockedSpeciesIds,
      'focusCoins': focusCoins,
    };
  }
}
