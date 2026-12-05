import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#63): the detail page's Add subtask reads its title as New
/// task does, so "*aldi" gives the subtask that label and leaves the
/// title; with quick add magic off the title stays as typed. A `+project`
/// only leaves the title: the subtask stays in its parent's project.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [
      sampleProject(id: 1, title: 'Shopping'),
      sampleProject(id: 2, title: 'Baumarkt'),
    ];
    data.tasks.all = [sampleTask(id: 1, title: 'Coffee')];
  });

  Future<void> addSubtask(
    WidgetTester tester,
    String title, {
    bool startDate = false,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      dateOnly: startDate,
      quickAddStartDate: startDate,
    );
    await tester.tap(find.text('Coffee').first);
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(TaskDetailSheet),
      matching: find.widgetWithText(TextField, en.taskDetailAddSubtask),
    );
    await tester.ensureVisible(field);
    await tester.enterText(field, title);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('"*aldi" sets the label and leaves the title', (tester) async {
    await addSubtask(tester, '1,49 € *aldi');

    expect(
      data.tasks.creates.single,
      const NewTask(projectId: 1, title: '1,49 €'),
    );
    expect(data.shared.labels.created.single.title, 'aldi');
    expect(data.tasks.updates, [
      (-1, const TaskChanges(labels: IdSetChange(added: {500}))),
      (
        -1,
        TaskChanges(
          relations: RelationChange(
            added: {const TaskRelationRef(TaskRelationKind.parentTask, 1)},
          ),
        ),
      ),
    ]);
  });

  testWidgets('with magic off the title stays as typed', (tester) async {
    data.shared.settings = const UserSettings(
      quickAddMagicMode: QuickAddMagicMode.disabled,
    );
    await addSubtask(tester, '1,49 € *aldi');

    expect(
      data.tasks.creates.single,
      const NewTask(projectId: 1, title: '1,49 € *aldi'),
    );
    expect(data.shared.labels.created, isEmpty);
    expect(data.tasks.updates.single.$2.labels, isNull);
  });

  testWidgets('"+Baumarkt" leaves the title, the subtask stays in the '
      "parent's project", (tester) async {
    await addSubtask(tester, 'Schrauben +Baumarkt *aldi');

    expect(
      data.tasks.creates.single,
      const NewTask(projectId: 1, title: 'Schrauben'),
    );
    expect(data.shared.labels.created.single.title, 'aldi');
    expect(data.tasks.updates.first, (
      -1,
      const TaskChanges(labels: IdSetChange(added: {500})),
    ));
  });

  // This fork (#143).
  testWidgets("a date in the title is the subtask's start date, a marked "
      'one its due date', (tester) async {
    await addSubtask(tester, 'Milch 9.12.2026', startDate: true);

    final create = data.tasks.creates.single;
    expect(create.title, 'Milch');
    expect(create.startDate, DateTime(2026, 12, 9).toUtc());
    expect(create.dueDate, isNull);
    expect(create.reminders, isEmpty);
  });

  testWidgets('"D9.12.2026" sets the due date at 23:59', (tester) async {
    await addSubtask(tester, 'Milch D9.12.2026', startDate: true);

    final create = data.tasks.creates.single;
    expect(create.title, 'Milch');
    expect(create.dueDate, DateTime(2026, 12, 9, 23, 59).toUtc());
    expect(create.startDate, isNull);
  });
}
