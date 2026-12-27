import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../constants/app_constants.dart';
import '../models/focus_session.dart';

class FocusCalendarWidget extends StatefulWidget {
  final List<String> activeGoalDates; // ISO YYYY-MM-DD strings where daily goal was met
  final List<FocusSession> sessions;
  final int dailyGoalPomodoros;

  const FocusCalendarWidget({
    super.key,
    required this.activeGoalDates,
    required this.sessions,
    required this.dailyGoalPomodoros,
  });

  @override
  State<FocusCalendarWidget> createState() => _FocusCalendarWidgetState();
}

class _FocusCalendarWidgetState extends State<FocusCalendarWidget> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  String _formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  List<FocusSession> _sessionsForDay(DateTime day) {
    return widget.sessions.where((s) {
      return s.completedAt.year == day.year &&
          s.completedAt.month == day.month &&
          s.completedAt.day == day.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedDayKey = _formatDateKey(_selectedDay);
    final selectedSessions = _sessionsForDay(_selectedDay);
    final healthySessions = selectedSessions.where((s) => s.isCompleted).toList();
    final witheredCount = selectedSessions.length - healthySessions.length;
    final selectedMinutes = healthySessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final isGoalMetOnSelected = widget.activeGoalDates.contains(selectedDayKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: TableCalendar(
            firstDay: DateTime.utc(2024, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() => _calendarFormat = format);
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: AppConstants.primaryForest.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: AppConstants.primaryForestDark,
                shape: BoxShape.circle,
              ),
            ),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final dateKey = _formatDateKey(day);
                final isGoalMet = widget.activeGoalDates.contains(dateKey);
                final dayCount = _sessionsForDay(day).where((s) => s.isCompleted).length;

                if (isGoalMet) {
                  return Container(
                    margin: const EdgeInsets.all(4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppConstants.primaryForest.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppConstants.primaryForest, width: 1.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppConstants.primaryForest,
                          ),
                        ),
                        const Icon(Icons.eco, size: 10, color: AppConstants.primaryForest),
                      ],
                    ),
                  );
                } else if (dayCount > 0) {
                  return Container(
                    margin: const EdgeInsets.all(4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppConstants.accentTeal.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${day.day}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppConstants.accentTeal,
                      ),
                    ),
                  );
                }
                return null;
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Selected Day Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.event, color: AppConstants.primaryForest, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}-${_selectedDay.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  if (isGoalMetOnSelected)
                    const Chip(
                      avatar: Icon(Icons.eco, size: 14, color: Colors.white),
                      label: Text('Goal Met', style: TextStyle(fontSize: 11, color: Colors.white)),
                      backgroundColor: AppConstants.primaryForestDark,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trees Grown: ${healthySessions.length}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Focus Time: ${selectedMinutes}m',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                witheredCount > 0
                    ? 'Goal: ${healthySessions.length}/${widget.dailyGoalPomodoros} · $witheredCount withered'
                    : 'Goal: ${healthySessions.length}/${widget.dailyGoalPomodoros} sessions',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.primaryForest,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
