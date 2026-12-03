import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/subtasks_section.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: subtasks go one level deep. A subtask offers no Add subtask;
/// one with subtasks from before still shows them, one without has no
/// Subtasks section at all.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    Task bare(Task task) => task.copyWith(relatedTasks: const {});
    final coffee = sampleTask(id: 1, title: 'Coffee');
    final offer = sampleTask(id: 2, title: 'Offer');
    final beans = sampleTask(id: 3, title: 'Beans');
    final grinder = sampleTask(id: 4, title: 'Grinder');
    data.tasks.all = [
      coffee.copyWith(
        relatedTasks: {
          TaskRelationKind.subtask: [offer, beans],
        },
      ),
      offer.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(coffee)],
        },
      ),
      // From before the rule: a subtask with a subtask of its own.
      beans.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(coffee)],
          TaskRelationKind.subtask: [grinder],
        },
      ),
      grinder.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(beans)],
        },
      ),
    ];
  });

  Future<void> openDetail(WidgetTester tester, String title) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2400));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      simpleDetailPage: true,
      oneSubtaskLevel: true,
    );
    await tester.tap(find.text(title).first);
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder matching) =>
      find.descendant(of: find.byType(TaskDetailSheet), matching: matching);

  testWidgets('a task without a parent offers Add subtask', (tester) async {
    await openDetail(tester, 'Coffee');

    expect(inSheet(find.byType(SubtasksSection)), findsOneWidget);
    expect(inSheet(find.text(en.taskDetailAddSubtask)), findsOneWidget);
  });

  testWidgets('a subtask without subtasks has no Subtasks section', (
    tester,
  ) async {
    await openDetail(tester, 'Offer');

    expect(inSheet(find.text(en.taskDetailParentTask)), findsOneWidget);
    expect(inSheet(find.byType(SubtasksSection)), findsNothing);
    expect(inSheet(find.text(en.taskDetailSubtasks)), findsNothing);
    expect(inSheet(find.text(en.taskDetailAddSubtask)), findsNothing);
  });

  testWidgets('a subtask still shows its subtasks from before, without Add '
      'subtask', (tester) async {
    await openDetail(tester, 'Beans');

    expect(inSheet(find.byType(SubtasksSection)), findsOneWidget);
    expect(inSheet(find.text(en.taskDetailSubtasks)), findsOneWidget);
    expect(inSheet(find.text('Grinder')), findsOneWidget);
    expect(inSheet(find.text(en.taskDetailAddSubtask)), findsNothing);
  });
}
