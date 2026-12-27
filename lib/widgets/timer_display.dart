import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/task.dart';
import '../models/tree_species.dart';
import 'growing_tree_widget.dart';

enum TimerMode { focus, shortBreak, longBreak }

class TimerDisplay extends StatelessWidget {
  final Task? activeTask;
  final TimerMode mode;
  final bool isTimerRunning;
  final int secondsLeft;
  final int totalSessionSeconds;
  final int completedInCycle;
  final int sessionsBeforeLongBreak;
  final TreeSpecies selectedSpecies;
  final VoidCallback onSelectTaskPrompt;
  final VoidCallback onClearActiveTask;
  final VoidCallback onCompleteActiveTask;
  final VoidCallback onTapTree;
  final ValueChanged<TimerMode> onModeChanged;
  final ValueChanged<int> onSelectDurationPreset;
  final VoidCallback onPauseTimer;
  final VoidCallback onResumeTimer;
  final VoidCallback onStopTimer;
  final VoidCallback onSkipBreak;

  const TimerDisplay({
    super.key,
    required this.activeTask,
    required this.mode,
    required this.isTimerRunning,
    required this.secondsLeft,
    required this.totalSessionSeconds,
    required this.completedInCycle,
    required this.sessionsBeforeLongBreak,
    required this.selectedSpecies,
    required this.onSelectTaskPrompt,
    required this.onClearActiveTask,
    required this.onCompleteActiveTask,
    required this.onTapTree,
    required this.onModeChanged,
    required this.onSelectDurationPreset,
    required this.onPauseTimer,
    required this.onResumeTimer,
    required this.onStopTimer,
    required this.onSkipBreak,
  });

  String get _timeString {
    final absSeconds = secondsLeft.clamp(0, 999999);
    final minutes = (absSeconds ~/ 60).toString().padLeft(2, '0');
    final remainingSeconds = (absSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainingSeconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBreak = mode != TimerMode.focus;
    final elapsedFraction = totalSessionSeconds > 0
        ? (1.0 - (secondsLeft / totalSessionSeconds)).clamp(0.0, 1.0)
        : 0.0;
    final accentColor = isBreak ? AppConstants.accentTeal : selectedSpecies.primaryColor;

    // Show tree preview at full bloom when idle so users see the species they chose,
    // and smoothly grow from seed -> full tree while a focus session is active!
    final visualProgress = isTimerRunning || secondsLeft < totalSessionSeconds
        ? elapsedFraction
        : 0.92;

    return Column(
      children: [
        // Mode Switcher Pill (Focus / Short Break / Long Break)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark ? AppConstants.darkSurface : AppConstants.lightSurfaceAlt,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _modeChip('Focus', TimerMode.focus, isDark),
              _modeChip('Short Break', TimerMode.shortBreak, isDark),
              _modeChip('Long Break', TimerMode.longBreak, isDark),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Active Task Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isTimerRunning
                  ? accentColor.withValues(alpha: 0.45)
                  : Colors.transparent,
            ),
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
          child: Row(
            children: [
              Icon(
                isBreak ? Icons.coffee : Icons.flag_circle,
                color: activeTask != null || isBreak ? accentColor : Colors.grey,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBreak
                          ? (mode == TimerMode.longBreak ? 'LONG BREAK' : 'SHORT BREAK')
                          : (activeTask != null ? 'FOCUSING ON' : 'FREE FOCUS'),
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.8,
                        color: accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      isBreak
                          ? 'Step away, stretch, and hydrate.'
                          : (activeTask?.title ?? 'Select a task or start planting'),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isBreak && activeTask != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${activeTask!.formattedCompletedPomodoros} / ${activeTask!.estimatedPomodoros} sessions · ${activeTask!.durationMinutes}m each',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ),
                  ],
                ),
              ),
              if (!isBreak && activeTask == null)
                TextButton(
                  onPressed: onSelectTaskPrompt,
                  child: const Text('Pick Task'),
                )
              else if (!isBreak && activeTask != null && !isTimerRunning) ...[
                IconButton(
                  icon: const Icon(Icons.check_circle_outline, color: AppConstants.primaryForest),
                  tooltip: 'Mark Task Complete',
                  onPressed: onCompleteActiveTask,
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                  tooltip: 'Detach Task',
                  onPressed: onClearActiveTask,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Forest Growing Ring
        GestureDetector(
          onTap: isBreak || isTimerRunning ? null : onTapTree,
          child: SizedBox(
            width: 264,
            height: 264,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 264,
                  height: 264,
                  child: CircularProgressIndicator(
                    value: 1.0 - elapsedFraction,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    backgroundColor: isDark ? Colors.white10 : Colors.black12,
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GrowingTreeWidget(
                          species: selectedSpecies,
                          progress: visualProgress,
                          isBreak: isBreak,
                          size: 122,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _timeString,
                          style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isDark ? Colors.white : AppConstants.darkBackground,
                          ),
                        ),
                        if (!isBreak)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                selectedSpecies.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isTimerRunning ? accentColor : Colors.grey,
                                ),
                              ),
                              if (!isTimerRunning) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.tune, size: 13, color: Colors.grey),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Pomodoro cycle dots (e.g. ● ● ○ ○)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(sessionsBeforeLongBreak, (index) {
            final filled = index < (completedInCycle % sessionsBeforeLongBreak);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? AppConstants.primaryForest
                    : (isDark ? Colors.white24 : Colors.black12),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),

        // Quick duration presets (only when focus timer is idle)
        if (!isBreak && !isTimerRunning && activeTask == null) ...[
          Wrap(
            spacing: 8,
            children: AppConstants.focusDurationPresets.map((mins) {
              final selected = (totalSessionSeconds ~/ 60) == mins;
              return ChoiceChip(
                label: Text('${mins}m'),
                selected: selected,
                selectedColor: selectedSpecies.primaryColor.withValues(alpha: 0.25),
                onSelected: (_) => onSelectDurationPreset(mins),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
        ] else
          const SizedBox(height: 8),

        // Explicit Controls
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              icon: Icon(
                isTimerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 26,
              ),
              label: Text(
                isTimerRunning
                    ? 'Pause'
                    : (secondsLeft < totalSessionSeconds ? 'Resume' : (isBreak ? 'Start Break' : 'Plant & Focus')),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isTimerRunning ? AppConstants.warningAmber : accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: isTimerRunning ? onPauseTimer : onResumeTimer,
            ),
            if (isTimerRunning || secondsLeft < totalSessionSeconds) ...[
              const SizedBox(width: 12),
              OutlinedButton.icon(
                icon: Icon(isBreak ? Icons.skip_next : Icons.stop_rounded, size: 22),
                label: Text(isBreak ? 'Skip' : 'Give Up'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isBreak ? AppConstants.accentTeal : AppConstants.errorRed,
                  side: BorderSide(
                    color: (isBreak ? AppConstants.accentTeal : AppConstants.errorRed)
                        .withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: isBreak ? onSkipBreak : onStopTimer,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _modeChip(String label, TimerMode target, bool isDark) {
    final selected = mode == target;
    final activeColor = target == TimerMode.focus
        ? AppConstants.primaryForest
        : AppConstants.accentTeal;

    return Expanded(
      child: GestureDetector(
        onTap: isTimerRunning ? null : () => onModeChanged(target),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? activeColor.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected
                  ? activeColor
                  : (isDark ? Colors.white60 : Colors.black54),
            ),
          ),
        ),
      ),
    );
  }
}
