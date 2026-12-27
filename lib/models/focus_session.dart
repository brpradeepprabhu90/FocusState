class FocusSession {
  final String id;
  final String? taskId;
  final String taskTitle;
  final String? projectId;
  final int durationMinutes;
  final DateTime startedAt;
  final DateTime completedAt;
  final String treeSpeciesId;
  final bool isCompleted; // false means withered (gave up early)
  final int coinsEarned;

  FocusSession({
    required this.id,
    this.taskId,
    required this.taskTitle,
    this.projectId,
    required this.durationMinutes,
    required this.startedAt,
    required this.completedAt,
    required this.treeSpeciesId,
    required this.isCompleted,
    this.coinsEarned = 0,
  });

  factory FocusSession.fromJson(Map<String, dynamic> json) {
    return FocusSession(
      id: json['id'] as String,
      taskId: json['taskId'] as String?,
      taskTitle: (json['taskTitle'] as String?) ?? 'Focus Session',
      projectId: json['projectId'] as String?,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: DateTime.parse(json['completedAt'] as String),
      treeSpeciesId: (json['treeSpeciesId'] as String?) ?? 'pine',
      isCompleted: (json['isCompleted'] as bool?) ?? true,
      coinsEarned: (json['coinsEarned'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'taskTitle': taskTitle,
      'projectId': projectId,
      'durationMinutes': durationMinutes,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt.toIso8601String(),
      'treeSpeciesId': treeSpeciesId,
      'isCompleted': isCompleted,
      'coinsEarned': coinsEarned,
    };
  }
}
