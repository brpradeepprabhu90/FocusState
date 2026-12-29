import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/project.dart';
import '../models/task.dart';

class TaskListItem extends StatelessWidget {
  final Task task;
  final Project project;
  final bool isCurrentActive;
  final bool isRunning;
  final ValueChanged<bool> onToggleCompleted;
  final ValueChanged<Task> onToggleTaskTimer;
  final ValueChanged<Task>? onEditTask;
  final ValueChanged<Task>? onDeleteTask;

  const TaskListItem({
    super.key,
    required this.task,
    required this.project,
    required this.isCurrentActive,
    required this.isRunning,
    required this.onToggleCompleted,
    required this.onToggleTaskTimer,
    this.onEditTask,
    this.onDeleteTask,
  });

  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(date.year, date.month, date.day);
    final diff = due.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return '${date.month}/${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pColor = task.isCompleted
        ? Colors.grey.withValues(alpha: 0.35)
        : AppConstants.priorityColor(task.priority);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isCurrentActive
            ? AppConstants.primaryForest.withValues(alpha: 0.12)
            : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface),
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
        border: Border.all(
          color: isRunning
              ? AppConstants.primaryForest
              : (isCurrentActive
                  ? AppConstants.primaryForest.withValues(alpha: 0.5)
                  : Colors.transparent),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14.5),
        child: Stack(
          children: [
            // Full-height left priority bar without using IntrinsicHeight
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 5, color: pColor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Checkbox(
                    value: task.isCompleted,
                    activeColor: AppConstants.primaryForest,
                    shape: const CircleBorder(),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (val) => onToggleCompleted(val ?? false),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                            color: task.isCompleted ? Colors.grey : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: project.color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                project.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: project.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.park_outlined,
                                  size: 13,
                                  color: AppConstants.primaryForest,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${task.formattedCompletedPomodoros}/${task.estimatedPomodoros}',
                                  style: const TextStyle(
                                    color: AppConstants.primaryForest,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.schedule, size: 13, color: Colors.grey[500]),
                                const SizedBox(width: 3),
                                Text(
                                  '${task.durationMinutes}m',
                                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                ),
                              ],
                            ),
                            if (task.dueDate != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 12,
                                    color: task.isOverdue ? AppConstants.errorRed : Colors.grey[500],
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _formatDueDate(task.dueDate!),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: task.isOverdue
                                          ? AppConstants.errorRed
                                          : Colors.grey[500],
                                      fontWeight: task.isOverdue
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            if (task.repeatFrequency != 'Never')
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.repeat,
                                    size: 13,
                                    color: AppConstants.warningAmber,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    task.repeatFrequency,
                                    style: const TextStyle(
                                      color: AppConstants.warningAmber,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!task.isCompleted)
                        IconButton(
                          iconSize: 32,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          icon: Icon(
                            isRunning ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color:
                                isRunning ? AppConstants.warningAmber : AppConstants.primaryForest,
                          ),
                          tooltip: isRunning ? 'Pause Focus' : 'Start Focus',
                          onPressed: () => onToggleTaskTimer(task),
                        ),
                      if (onEditTask != null || onDeleteTask != null)
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
                          onSelected: (value) {
                            if (value == 'edit') {
                              onEditTask?.call(task);
                            } else if (value == 'delete') {
                              onDeleteTask?.call(task);
                            }
                          },
                          itemBuilder: (_) => [
                            if (onEditTask != null)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                            if (onDeleteTask != null)
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: AppConstants.errorRed,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(color: AppConstants.errorRed),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
