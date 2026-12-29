import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/focus_session.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../widgets/add_project_dialog.dart';
import '../widgets/add_task_modal.dart';
import '../widgets/quick_focus_widget.dart';
import '../widgets/task_list_item.dart';

enum _TaskScope { all, today, upcoming }

class TasksAndRemindersTab extends StatefulWidget {
  final List<Project> projects;
  final List<Task> tasks;
  final List<FocusSession> sessions;
  final Task? activeTask;
  final bool isTimerRunning;
  final int defaultPomodoroMinutes;
  final Function(Task) onToggleTaskTimer;
  final void Function(Task, bool) onSetTaskCompleted;
  final ValueChanged<String> onDeleteTask;
  final Function(Task) onAddTask;
  final Function(Task)? onUpdateTask;
  final Function(Project) onAddProject;
  final Function(Project)? onUpdateProject;
  final Function(String)? onDeleteProject;
  final VoidCallback? onQuickStartFocus;

  const TasksAndRemindersTab({
    super.key,
    required this.projects,
    required this.tasks,
    required this.sessions,
    required this.activeTask,
    required this.isTimerRunning,
    required this.defaultPomodoroMinutes,
    required this.onToggleTaskTimer,
    required this.onSetTaskCompleted,
    required this.onDeleteTask,
    required this.onAddTask,
    this.onUpdateTask,
    required this.onAddProject,
    this.onUpdateProject,
    this.onDeleteProject,
    this.onQuickStartFocus,
  });

  @override
  State<TasksAndRemindersTab> createState() => _TasksAndRemindersTabState();
}

class _TasksAndRemindersTabState extends State<TasksAndRemindersTab> {
  String? _selectedProjectId;
  _TaskScope _scope = _TaskScope.all;
  bool _showCompleted = false;

  void _showAddProjectDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AddProjectDialog(onAddProject: widget.onAddProject),
    );
  }

  void _showEditProjectDialog(BuildContext context, Project project) {
    showDialog(
      context: context,
      builder: (ctx) => AddProjectDialog(
        project: project,
        onAddProject: widget.onAddProject,
        onUpdateProject: widget.onUpdateProject,
      ),
    );
  }

  void _confirmDeleteProject(BuildContext context, Project project) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project'),
        content: Text(
          'Delete "${project.name}"? Its tasks will remain under General.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDeleteProject?.call(project.id);
              setState(() => _selectedProjectId = null);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Remove "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDeleteTask(task.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddTaskBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => AddTaskModal(
        projects: widget.projects,
        initialProjectId: _selectedProjectId,
        defaultDurationMinutes: widget.defaultPomodoroMinutes,
        onAddTask: widget.onAddTask,
        onUpdateTask: widget.onUpdateTask,
      ),
    );
  }

  void _showEditTaskBottomSheet(BuildContext context, Task task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => AddTaskModal(
        projects: widget.projects,
        taskToEdit: task,
        defaultDurationMinutes: widget.defaultPomodoroMinutes,
        onAddTask: widget.onAddTask,
        onUpdateTask: widget.onUpdateTask,
      ),
    );
  }

  int _priorityRank(String priority) {
    switch (priority) {
      case 'High':
        return 0;
      case 'Medium':
        return 1;
      case 'Low':
      default:
        return 2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedProject =
        widget.projects.where((p) => p.id == _selectedProjectId).firstOrNull;

    final now = DateTime.now();
    final todayFocusMinutes = widget.sessions
        .where((s) =>
            s.isCompleted &&
            s.completedAt.year == now.year &&
            s.completedAt.month == now.month &&
            s.completedAt.day == now.day)
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);

    final pendingTasks = widget.tasks.where((t) {
      if (t.isCompleted) return false;
      if (_selectedProjectId != null && t.projectId != _selectedProjectId) {
        return false;
      }
      return switch (_scope) {
        _TaskScope.all => true,
        _TaskScope.today => t.isDueToday || t.isOverdue,
        _TaskScope.upcoming => t.isUpcoming,
      };
    }).toList()
      ..sort((a, b) => _priorityRank(a.priority).compareTo(_priorityRank(b.priority)));

    final completedTasks = widget.tasks.where((t) {
      if (!t.isCompleted) return false;
      if (_selectedProjectId != null && t.projectId != _selectedProjectId) {
        return false;
      }
      return true;
    }).toList();

    final estMinutesLeft = pendingTasks.fold<int>(
      0,
      (sum, t) =>
          sum +
          ((t.estimatedPomodoros - t.completedPomodoros).clamp(0, 99) * t.durationMinutes).round(),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskBottomSheet(context),
        backgroundColor: AppConstants.primaryForestDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                      'Tasks',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                      label: const Text('Project'),
                      onPressed: () => _showAddProjectDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Focus To-Do style summary metrics strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppConstants.darkSurface : AppConstants.lightSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _summaryMetric('Est. Time', '${estMinutesLeft}m', AppConstants.primaryIndigo),
                      _summaryMetric('To Do', '${pendingTasks.length}', AppConstants.warningAmber),
                      _summaryMetric('Focused Today', '${todayFocusMinutes}m', AppConstants.primaryForest),
                      _summaryMetric('Done', '${completedTasks.length}', AppConstants.accentTeal),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quick Focus banner
                if (widget.onQuickStartFocus != null)
                  QuickFocusWidget(
                    activeTask: widget.activeTask,
                    isTimerRunning: widget.isTimerRunning,
                    defaultMinutes: widget.defaultPomodoroMinutes,
                    onQuickStartFocus: widget.onQuickStartFocus!,
                  ),

                // Full-width scope switcher (All / Today / Upcoming — always visible)
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_TaskScope>(
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return AppConstants.primaryForest.withValues(alpha: 0.2);
                        }
                        return null;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return AppConstants.primaryForest;
                        }
                        return null;
                      }),
                    ),
                    segments: const [
                      ButtonSegment(value: _TaskScope.all, label: Text('All')),
                      ButtonSegment(value: _TaskScope.today, label: Text('Today')),
                      ButtonSegment(value: _TaskScope.upcoming, label: Text('Upcoming')),
                    ],
                    selected: {_scope},
                    onSelectionChanged: (sel) => setState(() => _scope = sel.first),
                  ),
                ),
                const SizedBox(height: 10),

                // Scrollable horizontal project filter pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All Projects'),
                        selected: _selectedProjectId == null,
                        visualDensity: VisualDensity.compact,
                        selectedColor: AppConstants.primaryForest.withValues(alpha: 0.22),
                        onSelected: (_) => setState(() => _selectedProjectId = null),
                      ),
                      ...widget.projects.map((proj) {
                        final isSelected = _selectedProjectId == proj.id;
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ChoiceChip(
                            avatar: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: proj.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            label: Text(proj.name),
                            selected: isSelected,
                            visualDensity: VisualDensity.compact,
                            selectedColor: proj.color.withValues(alpha: 0.22),
                            onSelected: (_) => setState(
                              () => _selectedProjectId = isSelected ? null : proj.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                if (selectedProject != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: selectedProject.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: selectedProject.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.folder, size: 18, color: selectedProject.color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedProject.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selectedProject.color,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: 'Edit Project',
                          onPressed: () => _showEditProjectDialog(context, selectedProject),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppConstants.errorRed),
                          tooltip: 'Delete Project',
                          onPressed: () => _confirmDeleteProject(context, selectedProject),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Task list + collapsible completed section
                Expanded(
                  child: pendingTasks.isEmpty && completedTasks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.task_alt, size: 56, color: Colors.grey),
                              const SizedBox(height: 10),
                              Text(
                                _scope == _TaskScope.all
                                    ? 'No tasks yet. Tap "New Task" to plan your focus.'
                                    : 'No tasks match this filter.',
                                style: const TextStyle(color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 96),
                          children: [
                            ...pendingTasks.map((task) {
                              final isCurrentActive = widget.activeTask?.id == task.id;
                              final isRunning = isCurrentActive && widget.isTimerRunning;
                              final proj = widget.projects.firstWhere(
                                (p) => p.id == task.projectId,
                                orElse: () => Project(id: '0', name: 'General', color: Colors.grey),
                              );

                              return TaskListItem(
                                task: task,
                                project: proj,
                                isCurrentActive: isCurrentActive,
                                isRunning: isRunning,
                                onToggleCompleted: (val) => widget.onSetTaskCompleted(task, val),
                                onToggleTaskTimer: widget.onToggleTaskTimer,
                                onEditTask: (t) => _showEditTaskBottomSheet(context, t),
                                onDeleteTask: (t) => _confirmDeleteTask(context, t),
                              );
                            }),
                            if (completedTasks.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _showCompleted = !_showCompleted),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _showCompleted
                                            ? Icons.keyboard_arrow_down
                                            : Icons.keyboard_arrow_right,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Completed (${completedTasks.length})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_showCompleted)
                                ...completedTasks.map((task) {
                                  final proj = widget.projects.firstWhere(
                                    (p) => p.id == task.projectId,
                                    orElse: () => Project(id: '0', name: 'General', color: Colors.grey),
                                  );
                                  return TaskListItem(
                                    task: task,
                                    project: proj,
                                    isCurrentActive: false,
                                    isRunning: false,
                                    onToggleCompleted: (val) => widget.onSetTaskCompleted(task, val),
                                    onToggleTaskTimer: widget.onToggleTaskTimer,
                                    onDeleteTask: (t) => _confirmDeleteTask(context, t),
                                  );
                                }),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryMetric(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }
}
