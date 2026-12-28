import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../services/notification_service.dart';

class AddTaskModal extends StatefulWidget {
  final List<Project> projects;
  final String? initialProjectId;
  final int defaultDurationMinutes;
  final Function(Task) onAddTask;
  final Task? taskToEdit;
  final Function(Task)? onUpdateTask;

  const AddTaskModal({
    super.key,
    required this.projects,
    this.initialProjectId,
    this.defaultDurationMinutes = 25,
    required this.onAddTask,
    this.taskToEdit,
    this.onUpdateTask,
  });

  @override
  State<AddTaskModal> createState() => _AddTaskModalState();
}

class _AddTaskModalState extends State<AddTaskModal> {
  late String _selectedProjId;
  late TextEditingController _titleController;
  late TextEditingController _durationController;
  String? _titleError;
  String _priority = 'Medium';
  DateTime? _dueDate;
  String? _reminderTime;
  String _repeatFrequency = AppConstants.repeatOptions.first;
  bool _enableNotification = true;
  int _estimatedPomodoros = 1;
  final List<String> _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  late List<String> _selectedDays;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _durationController = TextEditingController(
      text: widget.defaultDurationMinutes.toString(),
    );

    if (widget.taskToEdit != null) {
      final task = widget.taskToEdit!;
      _selectedProjId = widget.projects.any((p) => p.id == task.projectId)
          ? task.projectId
          : (widget.projects.isNotEmpty ? widget.projects.first.id : '');
      _titleController.text = task.title;
      _durationController.text = task.durationMinutes.toString();
      _priority = task.priority;
      _dueDate = task.dueDate;
      _reminderTime = task.reminderTime;
      _repeatFrequency = task.repeatFrequency;
      _enableNotification = task.enableNotification;
      _estimatedPomodoros = task.estimatedPomodoros;
      _selectedDays = task.repeatDays != null ? List.from(task.repeatDays!) : [];
    } else {
      _selectedProjId = widget.initialProjectId ??
          (widget.projects.isNotEmpty ? widget.projects.first.id : '');
      _selectedDays = [];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickReminderTime() async {
    final parsed = NotificationService.parseReminderTime(_reminderTime);
    final initial = parsed != null
        ? TimeOfDay(hour: parsed.hour, minute: parsed.minute)
        : TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null && mounted) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() {
        _reminderTime = '$hh:$mm';
        _enableNotification = true;
      });
    }
  }

  String _displayReminderTime(BuildContext context) {
    final parsed = NotificationService.parseReminderTime(_reminderTime);
    if (parsed == null) return _reminderTime ?? 'Reminder';
    return TimeOfDay(hour: parsed.hour, minute: parsed.minute).format(context);
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Please enter a task title');
      return;
    }

    final duration = (int.tryParse(_durationController.text) ?? widget.defaultDurationMinutes)
        .clamp(1, 180);
    final isEditing = widget.taskToEdit != null;

    final task = Task(
      id: isEditing ? widget.taskToEdit!.id : DateTime.now().millisecondsSinceEpoch.toString(),
      projectId: _selectedProjId,
      title: title,
      durationMinutes: duration,
      priority: _priority,
      dueDate: _dueDate,
      reminderTime: _reminderTime,
      repeatFrequency: _repeatFrequency,
      repeatDays: _selectedDays.isNotEmpty ? List.from(_selectedDays) : null,
      enableNotification: _enableNotification,
      isCompleted: isEditing ? widget.taskToEdit!.isCompleted : false,
      completedAt: isEditing ? widget.taskToEdit!.completedAt : null,
      timeSpentSeconds: isEditing ? widget.taskToEdit!.timeSpentSeconds : 0,
      estimatedPomodoros: _estimatedPomodoros,
      completedPomodoros: isEditing ? widget.taskToEdit!.completedPomodoros : 0.0,
      interruptedPomodoros: isEditing ? widget.taskToEdit!.interruptedPomodoros : 0,
    );

    if (isEditing && widget.onUpdateTask != null) {
      widget.onUpdateTask!(task);
    } else {
      widget.onAddTask(task);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.taskToEdit != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - bottomInset;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (availableHeight * 0.92).clamp(240.0, double.infinity),
          ),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isEditing ? Icons.edit_note : Icons.add_task,
                      color: AppConstants.primaryForest,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isEditing ? 'Edit Task' : 'New Task',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              autofocus: !isEditing,
              onChanged: (_) {
                if (_titleError != null) setState(() => _titleError = null);
              },
              decoration: InputDecoration(
                labelText: 'Task Title',
                hintText: 'What do you want to focus on?',
                errorText: _titleError,
                prefixIcon: const Icon(Icons.edit_note, color: AppConstants.primaryForest),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),

            // Priority chips
            const Text('Priority', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 6),
            Row(
              children: AppConstants.priorityOptions.map((level) {
                final color = AppConstants.priorityColor(level);
                final selected = _priority == level;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(level),
                    selected: selected,
                    selectedColor: color.withValues(alpha: 0.25),
                    labelStyle: TextStyle(
                      color: selected ? color : null,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) => setState(() => _priority = level),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Project dropdown
            if (widget.projects.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedProjId.isNotEmpty ? _selectedProjId : null,
                decoration: InputDecoration(
                  labelText: 'Project',
                  prefixIcon: const Icon(Icons.folder, color: AppConstants.primaryForest),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: widget.projects
                    .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedProjId = val);
                },
              ),
              const SizedBox(height: 12),
            ],

            // Estimated Pomodoros stepper + Duration
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          visualDensity: VisualDensity.compact,
                          onPressed: _estimatedPomodoros > 1
                              ? () => setState(() => _estimatedPomodoros--)
                              : null,
                        ),
                        Column(
                          children: [
                            Text(
                              '$_estimatedPomodoros',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const Text('Sessions', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          visualDensity: VisualDensity.compact,
                          onPressed: _estimatedPomodoros < 20
                              ? () => setState(() => _estimatedPomodoros++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Mins / Session',
                      prefixIcon: const Icon(Icons.timer_outlined, color: AppConstants.primaryForest),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Due Date & Reminder pickers
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      _dueDate == null
                          ? 'Due Date'
                          : '${_dueDate!.month}/${_dueDate!.day}/${_dueDate!.year}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: _pickDueDate,
                  ),
                ),
                if (_dueDate != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                    tooltip: 'Clear Due Date',
                    onPressed: () => setState(() => _dueDate = null),
                  ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.alarm, size: 16),
                    label: Text(
                      _reminderTime == null ? 'Reminder' : _displayReminderTime(context),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: _pickReminderTime,
                  ),
                ),
                if (_reminderTime != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                    tooltip: 'Clear Reminder',
                    onPressed: () => setState(() => _reminderTime = null),
                  ),
              ],
            ),
            if (_reminderTime != null) ...[
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppConstants.primaryForest,
                  size: 20,
                ),
                title: const Text('Reminder Notification', style: TextStyle(fontSize: 13)),
                value: _enableNotification,
                activeThumbColor: AppConstants.primaryForest,
                onChanged: (val) => setState(() => _enableNotification = val),
              ),
            ],
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              initialValue: _repeatFrequency,
              decoration: InputDecoration(
                labelText: 'Repeat',
                prefixIcon: const Icon(Icons.repeat, color: AppConstants.primaryForest),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: AppConstants.repeatOptions
                  .map((opt) => DropdownMenuItem(value: opt, child: Text('Repeat $opt')))
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _repeatFrequency = val;
                  if (val == 'Weekly' && _selectedDays.isEmpty) {
                    _selectedDays.addAll(_weekDays);
                  } else if (val != 'Weekly') {
                    _selectedDays.clear();
                  }
                });
              },
            ),
            if (_repeatFrequency == 'Weekly') ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _weekDays.map((day) {
                  final isSelected = _selectedDays.contains(day);
                  return FilterChip(
                    label: Text(day),
                    selected: isSelected,
                    selectedColor: AppConstants.primaryForest,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : null),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: Icon(isEditing ? Icons.check : Icons.save),
                label: Text(
                  isEditing ? 'Update Task' : 'Create Task',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryForestDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _save,
              ),
            ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}
