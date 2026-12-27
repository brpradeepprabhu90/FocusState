import 'package:flutter_test/flutter_test.dart';
import 'package:flow_state_app/app.dart';
import 'package:flow_state_app/models/app_settings.dart';
import 'package:flow_state_app/models/focus_session.dart';
import 'package:flow_state_app/models/tree_species.dart';

void main() {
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
}
