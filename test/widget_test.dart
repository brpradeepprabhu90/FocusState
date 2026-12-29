import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flow_state_app/app.dart';
import 'package:flow_state_app/controllers/app_controller.dart';
import 'package:flow_state_app/models/app_settings.dart';
import 'package:flow_state_app/models/focus_session.dart';
import 'package:flow_state_app/models/task.dart';
import 'package:flow_state_app/models/tree_species.dart';
import 'package:flow_state_app/services/notification_service.dart';
import 'package:flow_state_app/services/sync_service.dart';

void main() {
  setUp(() {
    SyncService.skipAutoInitialize = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('FlowStateApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FlowStateApp());
    expect(find.byType(FlowStateApp), findsOneWidget);
  });

  test('TreeSpecies lookup returns fallback for unknown id', () {
    final fallback = TreeSpecies.byId('nonexistent');
    expect(fallback.id, 'pine');
  });

  test('AppSettings copyWith preserves unspecified fields', () {
    final original = AppSettings(
      defaultPomodoroMinutes: 25,
      dailyGoalPomodoros: 6,
      focusCoins: 150,
      selectedTreeSpeciesId: 'sakura',
    );
    final updated = original.copyWith(defaultPomodoroMinutes: 45);
    expect(updated.defaultPomodoroMinutes, 45);
    expect(updated.dailyGoalPomodoros, 6);
    expect(updated.focusCoins, 150);
    expect(updated.selectedTreeSpeciesId, 'sakura');
  });

  test('FocusSession JSON round-trip preserves values', () {
    final now = DateTime(2026, 12, 26, 18, 0);
    final session = FocusSession(
      id: 's1',
      taskId: 't1',
      taskTitle: 'Write docs',
      projectId: 'p1',
      durationMinutes: 25,
      startedAt: now,
      completedAt: now.add(const Duration(minutes: 25)),
      treeSpeciesId: 'oak',
      isCompleted: true,
      coinsEarned: 25,
    );
    final restored = FocusSession.fromJson(session.toJson());
    expect(restored.id, 's1');
    expect(restored.treeSpeciesId, 'oak');
    expect(restored.isCompleted, true);
    expect(restored.coinsEarned, 25);
  });

  test('Completing a daily repeating task spawns the next occurrence', () async {
    final controller = AppController();
    await controller.init();
    final task = Task(
      id: 't_rep',
      projectId: controller.projects.first.id,
      title: 'Read 25m',
      durationMinutes: 25,
      dueDate: DateTime(2026, 12, 27),
      repeatFrequency: 'Daily',
    );
    controller.addNewTask(task);

    final spawned = controller.setTaskCompleted(task, true);
    expect(spawned, isTrue);
    expect(controller.tasks.length, 2);
    expect(controller.tasks.last.isCompleted, isFalse);
    expect(controller.tasks.last.dueDate, isNotNull);
  });

  test('Completing a session awards coins without auto-completing task', () async {
    final controller = AppController();
    await controller.init();
    final task = Task(
      id: 't_multi',
      projectId: controller.projects.first.id,
      title: 'Deep build',
      durationMinutes: 25,
      estimatedPomodoros: 4,
    );
    controller.addNewTask(task);
    controller.selectTaskForFocus(task);

    final session = controller.recordCompletedSession(
      durationMinutes: 25,
      startedAt: DateTime.now().subtract(const Duration(minutes: 25)),
    );
    expect(session.isCompleted, isTrue);
    expect(controller.settings.focusCoins, 25);
    expect(task.completedPomodoros, 1.0);
    expect(task.isCompleted, isFalse);
  });

  test('Deleting active task clears activeTask and stops timer', () async {
    final controller = AppController();
    await controller.init();
    final task = Task(
      id: 't_del',
      projectId: controller.projects.first.id,
      title: 'Temp',
      durationMinutes: 25,
    );
    controller.addNewTask(task);
    controller.toggleTaskTimer(task);
    expect(controller.activeTask?.id, 't_del');
    expect(controller.isTimerRunning, isTrue);

    controller.deleteTask('t_del');
    expect(controller.activeTask, isNull);
    expect(controller.isTimerRunning, isFalse);
  });

  test('NotificationService parses 12h and 24h reminder times', () {
    expect(NotificationService.parseReminderTime('14:30'), (hour: 14, minute: 30));
    expect(NotificationService.parseReminderTime('9:05'), (hour: 9, minute: 5));
    expect(NotificationService.parseReminderTime('2:30 PM'), (hour: 14, minute: 30));
    expect(NotificationService.parseReminderTime('12:00 AM'), (hour: 0, minute: 0));
    expect(NotificationService.parseReminderTime('12:15 PM'), (hour: 12, minute: 15));
    expect(NotificationService.parseReminderTime('invalid'), isNull);
  });

  test('TreeSpecies catalog has 100 unique species and endless generator continues beyond 100', () {
    expect(TreeSpecies.all.length, 100);
    expect(TreeSpecies.all.map((s) => s.id).toSet().length, 100);
    expect(TreeSpecies.all.map((s) => s.name).toSet().length, 100);

    final initial = TreeSpecies.visibleForPicker(['pine', 'oak']);
    expect(initial.visible.length, 12); // 2 owned + 10 next locked
    expect(initial.hasMoreEndless, isTrue);

    final allBaseOwned = TreeSpecies.all.map((s) => s.id).toList();
    final endless = TreeSpecies.visibleForPicker(allBaseOwned);
    expect(endless.visible.length, 110); // 100 owned + 10 procedural locked
    expect(endless.visible.last.id, 'gen_109');
    expect(TreeSpecies.byId('gen_109').name, endless.visible.last.name);
  });
}
