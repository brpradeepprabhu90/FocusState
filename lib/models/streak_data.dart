class StreakData {
  final int currentStreak;
  final int longestStreak;
  final List<String> activeDates; // ISO YYYY-MM-DD strings where daily goal was met

  StreakData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.activeDates = const [],
  });

  factory StreakData.fromJson(Map<String, dynamic> json) {
    return StreakData(
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      activeDates: json['activeDates'] != null
          ? List<String>.from(json['activeDates'] as List)
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'activeDates': activeDates,
    };
  }
}
