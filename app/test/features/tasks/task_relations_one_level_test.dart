import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/add_relation_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/task_relations_page.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: no relation makes a second level of subtasks. A subtask
/// offers no Subtask kind, a task with subtasks no Parent task kind, and
/// the search offers no task that would end up two levels deep. A grey
/// line names a kind left out.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    Task bare(Task task) => task.copyWith(relatedTasks: const {});
    final coffee = sampleTask(id: 1, title: 'Coffee');
    final offer = sampleTask(id: 2, title: 'Offer');
    final tea = sampleTask(id: 3, title: 'Tea');
    final leaves = sampleTask(id: 4, title: 'Leaves');
    data.tasks.all = [
      coffee.copyWith(
        relatedTasks: {
          TaskRelationKind.subtask: [offer],
        },
      ),
      offer.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(coffee)],
        },
      ),
      tea.copyWith(
        relatedTasks: {
          TaskRelationKind.subtask: [leaves],
        },
      ),
      leaves.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(tea)],
        },
      ),
      sampleTask(id: 5, title: 'Milk'),
    ];
  });

  Future<void> openRelations(
    WidgetTester tester,
    String title, {
    bool oneSubtaskLevel = true,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2400));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      simpleDetailPage: true,
      oneSubtaskLevel: oneSubtaskLevel,
    );
    await tester.tap(find.text(title).first);
    await tester.pumpAndSettle();
    final row = find.descendant(
      of: find.descendant(
        of: find.byType(TaskDetailSheet),
        matching: find.byKey(const ValueKey('add-relation')),
      ),
      matching: find.byType(DetailPageRow),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(TaskRelationsPage), findsOneWidget);
  }

  Finder addRow(String key) => find.byWidgetPredicate(
    (widget) => widget is DetailAddRow && widget.key == ValueKey(key),
  );

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.text(en.taskRelationsMore));
    await tester.pumpAndSettle();
    final more = find.text(en.taskDetailAddRelation);
    await tester.ensureVisible(more.last);
    await tester.pumpAndSettle();
    await tester.tap(more.last);
    await tester.pumpAndSettle();
    expect(find.byType(AddRelationSheet), findsOneWidget);
  }

  Finder inPicker(Finder matching) =>
      find.descendant(of: find.byType(AddRelationSheet), matching: matching);

  Future<List<String>> offeredKinds(WidgetTester tester) async {
    await tester.tap(inPicker(find.text(en.taskRelationRelated)));
    await tester.pumpAndSettle();
    final kinds = [
      for (final item in tester.widgetList<DropdownMenuItem<TaskRelationKind>>(
        find.byType(DropdownMenuItem<TaskRelationKind>),
      ))
        (item.child as Text).data!,
    ];
    return kinds.toSet().toList();
  }

  Future<void> pickKind(
    WidgetTester tester,
    String current,
    String kind,
  ) async {
    await tester.tap(inPicker(find.text(current)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(kind).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a subtask offers neither Add subtask nor the Subtask kind', (
    tester,
  ) async {
    await openRelations(tester, 'Offer');

    expect(addRow('relations-add-subtask'), findsNothing);
    expect(find.text(en.taskDetailSubtasks), findsNothing);
    expect(addRow('relations-add-parent'), findsOneWidget);

    await openPicker(tester);
    // A grey line says why.
    expect(inPicker(find.text(en.addRelationNoSubtask)), findsOneWidget);
    expect(inPicker(find.text(en.addRelationNoParent)), findsNothing);
    final kinds = await offeredKinds(tester);
    expect(kinds, isNot(contains(en.taskRelationSubtask)));
    expect(kinds, contains(en.taskRelationParentTask));
  });

  testWidgets('a task with subtasks offers neither Add parent task nor the '
      'Parent task kind', (tester) async {
    await openRelations(tester, 'Coffee');

    expect(addRow('relations-add-parent'), findsNothing);
    expect(find.text(en.taskDetailParentTask), findsNothing);
    expect(addRow('relations-add-subtask'), findsOneWidget);

    await openPicker(tester);
    expect(inPicker(find.text(en.addRelationNoParent)), findsOneWidget);
    expect(inPicker(find.text(en.addRelationNoSubtask)), findsNothing);
    final kinds = await offeredKinds(tester);
    expect(kinds, isNot(contains(en.taskRelationParentTask)));
    expect(kinds, contains(en.taskRelationSubtask));
  });

  testWidgets('as a subtask the search offers no task with subtasks', (
    tester,
  ) async {
    await openRelations(tester, 'Milk');
    await tester.tap(addRow('relations-add-subtask'));
    await tester.pumpAndSettle();

    expect(inPicker(find.text(en.taskRelationSubtask)), findsOneWidget);
    // Every kind offered, no hint.
    expect(inPicker(find.text(en.addRelationNoSubtask)), findsNothing);
    expect(inPicker(find.text(en.addRelationNoParent)), findsNothing);
    expect(inPicker(find.text('Coffee')), findsNothing);
    expect(inPicker(find.text('Tea')), findsNothing);
    expect(inPicker(find.text('Offer')), findsOneWidget);
    expect(inPicker(find.text('Leaves')), findsOneWidget);
  });

  testWidgets('as a parent the search offers no subtask', (tester) async {
    await openRelations(tester, 'Milk');
    await tester.tap(addRow('relations-add-parent'));
    await tester.pumpAndSettle();

    expect(inPicker(find.text(en.taskRelationParentTask)), findsOneWidget);
    expect(inPicker(find.text('Offer')), findsNothing);
    expect(inPicker(find.text('Leaves')), findsNothing);
    expect(inPicker(find.text('Coffee')), findsOneWidget);
    expect(inPicker(find.text('Tea')), findsOneWidget);

    // Switched to Subtask, the subtasks come and the parents go.
    await pickKind(tester, en.taskRelationParentTask, en.taskRelationSubtask);
    expect(inPicker(find.text('Offer')), findsOneWidget);
    expect(inPicker(find.text('Coffee')), findsNothing);
  });

  testWidgets('a default kind the task may not get starts at Related', (
    tester,
  ) async {
    data.shared.settings = const UserSettings(
      defaultTaskRelationType: TaskRelationKind.subtask,
    );
    await openRelations(tester, 'Offer');
    await openPicker(tester);

    expect(inPicker(find.text(en.taskRelationRelated)), findsOneWidget);
    expect(inPicker(find.text(en.taskRelationSubtask)), findsNothing);
  });

  testWidgets('without the rule every kind and task stays offered', (
    tester,
  ) async {
    await openRelations(tester, 'Offer', oneSubtaskLevel: false);

    expect(addRow('relations-add-subtask'), findsOneWidget);
    await openPicker(tester);
    expect(inPicker(find.text(en.addRelationNoSubtask)), findsNothing);
    expect(await offeredKinds(tester), contains(en.taskRelationSubtask));
  });
}
