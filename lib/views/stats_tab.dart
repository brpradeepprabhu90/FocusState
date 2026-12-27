import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/focus_session.dart';
import '../models/project.dart';
import '../models/streak_data.dart';
import '../models/task.dart';
import '../widgets/daily_goal_modal.dart';
import '../widgets/focus_calendar_widget.dart';
import '../widgets/forest_garden_widget.dart';
import '../widgets/stat_card.dart';

enum _StatsPeriod { day, week, month, all }

class StatsProgressTab extends StatefulWidget {
  final List<Project> projects;
  final List<Task> tasks;
  final List<FocusSession> sessions;
  final AppSettings settings;
  final StreakData streakData;
  final ValueChanged<int> onUpdateDailyGoal;

  const StatsProgressTab({
    super.key,
    required this.projects,
    required this.tasks,
    required this.sessions,
    required this.settings,
    required this.streakData,
    required this.onUpdateDailyGoal,
  });

  @override
  State<StatsProgressTab> createState() => _StatsProgressTabState();
}

class _StatsProgressTabState extends State<StatsProgressTab> {
  _StatsPeriod _period = _StatsPeriod.day;

  String _formatMinutes(int minutes) {
    if (minutes <= 0) return '0m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0) {
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
    return '${mins}m';
  }

  void _showSetGoalModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DailyGoalModal(
        currentGoalPomodoros: widget.settings.dailyGoalPomodoros,
        defaultPomodoroMinutes: widget.settings.defaultPomodoroMinutes,
        onSaveGoal: widget.onUpdateDailyGoal,
      ),
    );
  }

  List<FocusSession> _filteredSessions() {
    final now = DateTime.now();
    return widget.sessions.where((s) {
      final dt = s.completedAt;
      return switch (_period) {
        _StatsPeriod.day =>
          dt.year == now.year && dt.month == now.month && dt.day == now.day,
        _StatsPeriod.week => dt.isAfter(
            DateTime(now.year, now.month, now.day - (now.weekday - 1))
                .subtract(const Duration(seconds: 1)),
          ),
        _StatsPeriod.month => dt.year == now.year && dt.month == now.month,
        _StatsPeriod.all => true,
      };
    }).toList();
  }

  String get _periodLabel {
    return switch (_period) {
      _StatsPeriod.day => "Today's",
      _StatsPeriod.week => 'Weekly',
      _StatsPeriod.month => 'Monthly',
      _StatsPeriod.all => 'All-Time',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final filtered = _filteredSessions();
    final healthyFiltered = filtered.where((s) => s.isCompleted).toList();
    final periodMinutes = healthyFiltered.fold<int>(0, (sum, s) => sum + s.durationMinutes);

    final todayCompletedSessions = widget.sessions
        .where((s) =>
            s.isCompleted &&
            s.completedAt.year == now.year &&
            s.completedAt.month == now.month &&
            s.completedAt.day == now.day)
        .length;

    final goalTarget = widget.settings.dailyGoalPomodoros;
    final goalProgress = goalTarget > 0 ? (todayCompletedSessions / goalTarget).clamp(0.0, 1.0) : 0.0;
    final isGoalAchieved = todayCompletedSessions >= goalTarget;

    // Project distribution for selected period
    final Map<String, int> minutesByProject = {};
    for (final s in healthyFiltered) {
      final key = (s.projectId != null && s.projectId!.isNotEmpty) ? s.projectId! : '__general__';
      minutesByProject[key] = (minutesByProject[key] ?? 0) + s.durationMinutes;
    }
    final sortedProjectEntries = minutesByProject.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Forest & Stats',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.flag_outlined, size: 16),
                    label: const Text('Daily Goal'),
                    onPressed: () => _showSetGoalModal(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Period Segmented Selector (Day / Week / Month / All)
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_StatsPeriod>(
                  segments: const [
                    ButtonSegment(value: _StatsPeriod.day, label: Text('Day')),
                    ButtonSegment(value: _StatsPeriod.week, label: Text('Week')),
                    ButtonSegment(value: _StatsPeriod.month, label: Text('Month')),
                    ButtonSegment(value: _StatsPeriod.all, label: Text('All')),
                  ],
                  selected: {_period},
                  onSelectionChanged: (selection) {
                    setState(() => _period = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Forest Garden Meadow
              ForestGardenWidget(
                sessions: filtered,
                periodLabel: _periodLabel,
              ),
              const SizedBox(height: 16),

              // 4 Key Stat Cards
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Focus Time',
                      value: _formatMinutes(periodMinutes),
                      icon: Icons.schedule,
                      color: AppConstants.primaryForest,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Trees Grown',
                      value: '${healthyFiltered.length}',
                      icon: Icons.park,
                      color: AppConstants.accentTeal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Current Streak',
                      value: '${widget.streakData.currentStreak}d',
                      icon: Icons.eco,
                      color: AppConstants.primaryIndigo,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Best Streak',
                      value: '${widget.streakData.longestStreak}d',
                      icon: Icons.emoji_events_outlined,
                      color: AppConstants.warningAmber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Daily Goal Progress
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isGoalAchieved
                        ? AppConstants.primaryForest
                        : AppConstants.primaryForest.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isGoalAchieved ? Icons.check_circle : Icons.track_changes,
                              color: AppConstants.primaryForest,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              "Today's Focus Goal",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ],
                        ),
                        Text(
                          '$todayCompletedSessions / $goalTarget sessions',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppConstants.primaryForest,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: goalProgress,
                        minHeight: 10,
                        backgroundColor: isDark ? Colors.white10 : Colors.black12,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppConstants.primaryForest),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Project Focus Breakdown
              if (sortedProjectEntries.isNotEmpty) ...[
                const Text(
                  'Time by Project',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: sortedProjectEntries.map((entry) {
                      final proj = widget.projects.where((p) => p.id == entry.key).firstOrNull;
                      final name = proj?.name ?? 'General';
                      final color = proj?.color ?? Colors.grey;
                      final ratio = periodMinutes > 0 ? entry.value / periodMinutes : 0.0;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  ],
                                ),
                                Text(
                                  '${_formatMinutes(entry.value)} (${(ratio * 100).round()}%)',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                backgroundColor: isDark ? Colors.white10 : Colors.black12,
                                valueColor: AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // Monthly Activity Calendar
              const Text(
                'Activity Calendar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              FocusCalendarWidget(
                activeGoalDates: widget.streakData.activeDates,
                sessions: widget.sessions,
                dailyGoalPomodoros: widget.settings.dailyGoalPomodoros,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
