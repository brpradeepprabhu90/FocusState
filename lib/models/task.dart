class Task {
  final String id;
  String projectId;
  final String title;
  final int durationMinutes; // minutes per pomodoro session
  final String priority; // 'High', 'Medium', 'Low'
  final DateTime? dueDate;
  final String? reminderTime;
  final String repeatFrequency; // 'Never', 'Daily', 'Weekly', 'Monthly'
  final List<String>? repeatDays;
  final bool enableNotification;
  bool isCompleted;
  DateTime? completedAt;
  int timeSpentSeconds;
  final int estimatedPomodoros;
  double completedPomodoros;
  int interruptedPomodoros;

  Task({
    required this.id,
    required this.projectId,
    required this.title,
    required this.durationMinutes,
    this.priority = 'Medium',
    this.dueDate,
    this.reminderTime,
    this.repeatFrequency = 'Never',
    this.repeatDays,
    this.enableNotification = true,
    this.isCompleted = false,
    this.completedAt,
    this.timeSpentSeconds = 0,
    this.estimatedPomodoros = 1,
    this.completedPomodoros = 0.0,
    this.interruptedPomodoros = 0,
  });

  String get formattedCompletedPomodoros {
    final val = double.parse(completedPomodoros.toStringAsFixed(1));
    if (val == val.toInt().toDouble()) {
      return val.toInt().toString();
    }
    return val.toString();
  }

  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;
  }

  bool get isOverdue {
    if (dueDate == null || isCompleted) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(today);
  }

  bool get isUpcoming {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isAfter(today);
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      projectId: (json['projectId'] as String?) ?? '',
      title: json['title'] as String,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      priority: (json['priority'] as String?) ?? 'Medium',
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate'] as String) : null,
      reminderTime: json['reminderTime'] as String?,
      repeatFrequency: (json['repeatFrequency'] as String?) ?? 'Never',
      repeatDays: json['repeatDays'] != null ? List<String>.from(json['repeatDays'] as List) : null,
      enableNotification: (json['enableNotification'] as bool?) ?? true,
      isCompleted: (json['isCompleted'] as bool?) ?? false,
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null,
      timeSpentSeconds: (json['timeSpentSeconds'] as num?)?.toInt() ?? 0,
      estimatedPomodoros: (json['estimatedPomodoros'] as num?)?.toInt() ?? 1,
      completedPomodoros: (json['completedPomodoros'] as num?)?.toDouble() ?? 0.0,
      interruptedPomodoros: (json['interruptedPomodoros'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'title': title,
      'durationMinutes': durationMinutes,
      'priority': priority,
      'dueDate': dueDate?.toIso8601String(),
      'reminderTime': reminderTime,
      'repeatFrequency': repeatFrequency,
      'repeatDays': repeatDays,
      'enableNotification': enableNotification,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'timeSpentSeconds': timeSpentSeconds,
      'estimatedPomodoros': estimatedPomodoros,
      'completedPomodoros': completedPomodoros,
      'interruptedPomodoros': interruptedPomodoros,
    };
  }
}
