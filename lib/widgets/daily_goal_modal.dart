import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

class DailyGoalModal extends StatefulWidget {
  final int currentGoalPomodoros;
  final int defaultPomodoroMinutes;
  final ValueChanged<int> onSaveGoal;

  const DailyGoalModal({
    super.key,
    required this.currentGoalPomodoros,
    required this.defaultPomodoroMinutes,
    required this.onSaveGoal,
  });

  @override
  State<DailyGoalModal> createState() => _DailyGoalModalState();
}

class _DailyGoalModalState extends State<DailyGoalModal> {
  late int _selectedGoal;

  @override
  void initState() {
    super.initState();
    _selectedGoal = widget.currentGoalPomodoros;
  }

  @override
  Widget build(BuildContext context) {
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
                    const Row(
                      children: [
                        Icon(Icons.track_changes, color: AppConstants.primaryForest, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Set Daily Focus Goal',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Choose how many Focus Sessions (${widget.defaultPomodoroMinutes}m each) you want to complete each day to nurture your garden.',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  initialValue: _selectedGoal,
                  decoration: InputDecoration(
                    labelText: 'Daily Goal Target',
                    prefixIcon: const Icon(Icons.stars, color: Colors.amber),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: List.generate(12, (index) => index + 1)
                      .map((count) => DropdownMenuItem(
                            value: count,
                            child: Text('$count Focus Session${count > 1 ? 's' : ''} (${count * widget.defaultPomodoroMinutes} minutes)'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedGoal = val;
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Save Daily Goal', style: TextStyle(fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryForestDark,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      widget.onSaveGoal(_selectedGoal);
                      Navigator.pop(context);
                    },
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
