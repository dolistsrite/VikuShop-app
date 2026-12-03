import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/label_picker.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/add_relation_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/label_user_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/server_connections.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#83): a subtask row's ⋮ opens a drop-down at the button with
/// Delete, Set start, Set end, Change labels, Move to another task and
/// Make it a task of its own; the parent row on a subtask's page keeps only
/// the last, as a menu of one.
void main() {
  // A Saturday.
  final now = DateTime(2026, 10, 10, 12);
  final aldi = sampleLabel(id: 1, title: 'Aldi');
  late SyncFakes data;

  Task milk() => sampleTask(id: 2, title: 'Milk');
  Task rye() => sampleTask(id: 4, title: 'Rye');

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Groceries',
        relatedTasks: {
          TaskRelationKind.subtask: [milk()],
        },
      ),
      milk().copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [sampleTask(id: 1, title: 'Groceries')],
        },
      ),
      sampleTask(
        id: 3,
        title: 'Bakery',
        relatedTasks: {
          TaskRelationKind.subtask: [rye()],
        },
      ),
      rye().copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [sampleTask(id: 3, title: 'Bakery')],
        },
      ),
    ];
    data.tasks.knownLabels[aldi.id] = aldi;
  });

  Future<void> openTask(
    WidgetTester tester,
    String title, {
    bool autoEndOnSunday = false,
    bool trash = false,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      autoEndOnSunday: autoEndOnSunday,
      connection: trash ? fullServer280() : null,
      overrides: [
        labelRepositoryProvider.overrideWithValue(
          FakeLabelRepository(labels: [aldi]),
        ),
      ],
    );
    await tester.tap(find.text(title).first);
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder matching) => find.descendant(
    of: find.byType(TaskDetailSheet).last,
    matching: matching,
  );

  Finder menuButton(String title) =>
      inSheet(find.byTooltip(en.relationRowActions(title)));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String title, String entry) async {
    await tap(tester, menuButton(title));
    await tap(
      tester,
      find.descendant(
        of: find.byType(PopupMenuItem<int>),
        matching: find.text(entry),
      ),
    );
  }

  /// The option sheet or dialog over the page.
  Finder over(Finder finder) => find.descendant(
    of: find
        .byWidgetPredicate(
          (widget) => widget is Dialog || widget is BottomSheet,
        )
        .last,
    matching: finder,
  );

  testWidgets('the ⋮ opens a drop-down at the button with the six entries, '
      'without done or open', (tester) async {
    await openTask(tester, 'Groceries');

    final button = menuButton('Milk');
    expect(button, findsOneWidget);
    expect(
      tester.getSemantics(button),
      isSemantics(
        tooltip: en.relationRowActions('Milk'),
        isButton: true,
        hasTapAction: true,
      ),
    );
    final sheets = find.byType(BottomSheet).evaluate().length;
    await tap(tester, button);

    final items = find.byType(PopupMenuItem<int>);
    expect(
      [
        for (final item in tester.widgetList<PopupMenuItem<int>>(items))
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byWidget(item),
                  matching: find.byType(Text),
                ),
              )
              .data,
      ],
      [
        en.subtaskMenuDelete,
        en.subtaskMenuStart,
        en.subtaskMenuEnd,
        en.subtaskMenuLabels,
        en.subtaskMenuMove,
        en.subtaskMenuDetach,
      ],
    );
    // A drop-down by the button, not a sheet from below.
    expect(find.byType(BottomSheet).evaluate(), hasLength(sheets));
    final menuTop = tester.getTopLeft(items.first).dy;
    expect(
      (menuTop - tester.getTopLeft(button).dy).abs(),
      lessThan(kMinInteractiveDimension * 2),
    );
  });

  testWidgets('Delete asks, deletes only the subtask, keeps the page and '
      'offers Undo, which restores it', (tester) async {
    await openTask(tester, 'Groceries', trash: true);

    await choose(tester, 'Milk', en.subtaskMenuDelete);
    expect(find.text(en.taskDeleteDialogTitle), findsOneWidget);
    await tap(tester, find.text(en.taskDeleteDialogConfirm));

    expect(data.tasks.writes, ['delete 2']);
    expect(find.byType(TaskDetailSheet), findsOneWidget);
    expect(inSheet(find.text('Groceries')), findsOneWidget);
    expect(find.text(en.taskMovedToTrash), findsOneWidget);

    await tap(tester, find.text(en.undo));
    expect(data.tasks.writes, ['delete 2', 'restore 2']);
  });

  testWidgets("Set start sets the subtask's start, ending it on the Sunday "
      'with the auto end on', (tester) async {
    await openTask(tester, 'Groceries', autoEndOnSunday: true);

    await choose(tester, 'Milk', en.subtaskMenuStart);
    await tap(tester, over(find.text(en.shortcutToday)));

    expect(data.tasks.updates, [
      (
        2,
        TaskChanges(
          startDate: DateChange.set(now.toUtc()),
          endDate: DateChange.set(DateTime(2026, 10, 11, 23, 59).toUtc()),
        ),
      ),
    ]);
  });

  testWidgets("Set end sets the subtask's end", (tester) async {
    await openTask(tester, 'Groceries');

    await choose(tester, 'Milk', en.subtaskMenuEnd);
    expect(over(find.text(en.taskDetailEndDate)), findsOneWidget);
    await tap(tester, over(find.text(en.shortcutToday)));

    final (id, changes) = data.tasks.updates.single;
    expect(id, 2);
    expect(changes.startDate, isNull);
    expect(changes.endDate, isNotNull);
  });

  testWidgets('Change labels opens the label picker for the subtask', (
    tester,
  ) async {
    await openTask(tester, 'Groceries');

    await choose(tester, 'Milk', en.subtaskMenuLabels);
    expect(find.byType(LabelPicker), findsOneWidget);
    await tap(
      tester,
      find.descendant(
        of: find.byType(LabelPicker),
        matching: find.widgetWithText(CheckboxListTile, 'Aldi'),
      ),
    );
    await tap(
      tester,
      find.descendant(
        of: find.byType(LabelPicker),
        matching: find.text(en.pickerDone),
      ),
    );

    expect(data.tasks.updates.last, (
      2,
      const TaskChanges(labels: IdSetChange(added: {1})),
    ));
  });

  testWidgets('Move offers only tasks without a parent, then swaps the '
      'parent in one write', (tester) async {
    await openTask(tester, 'Groceries');

    await choose(tester, 'Milk', en.subtaskMenuMove);
    final picker = find.byType(AddRelationSheet);
    expect(picker, findsOneWidget);
    expect(
      find.descendant(of: picker, matching: find.text(en.subtaskMoveTitle)),
      findsOneWidget,
    );
    // No kind to choose; neither the parent it has, nor a subtask.
    expect(
      find.descendant(
        of: picker,
        matching: find.byType(DropdownButtonFormField<TaskRelationKind>),
      ),
      findsNothing,
    );
    Finder candidate(String title) =>
        find.descendant(of: picker, matching: find.text(title));
    expect(candidate('Groceries'), findsNothing);
    expect(candidate('Rye'), findsNothing);
    expect(candidate('Milk'), findsNothing);

    await tap(tester, candidate('Bakery'));

    expect(data.tasks.updates.single, (
      2,
      TaskChanges(
        relations: RelationChange(
          removed: {const TaskRelationRef(TaskRelationKind.parentTask, 1)},
          added: {const TaskRelationRef(TaskRelationKind.parentTask, 3)},
        ),
      ),
    ));
  });

  testWidgets('Make it a task of its own asks, then removes the relation', (
    tester,
  ) async {
    await openTask(tester, 'Groceries');

    await choose(tester, 'Milk', en.subtaskMenuDetach);
    expect(find.text(en.taskRelationRemoveTitle), findsOneWidget);
    await tap(tester, find.text(en.taskRelationRemoveConfirm));

    expect(data.tasks.updates.single, (
      1,
      TaskChanges(
        relations: RelationChange(
          removed: {const TaskRelationRef(TaskRelationKind.subtask, 2)},
        ),
      ),
    ));
  });

  testWidgets("the parent row on a subtask's page has a menu of one, "
      'Make it a task of its own', (tester) async {
    await openTask(tester, 'Groceries');
    await tap(tester, inSheet(find.text('Milk')));

    await tap(tester, menuButton('Groceries'));
    final items = find.byType(PopupMenuItem<int>);
    expect(items, findsOneWidget);
    expect(
      find.descendant(of: items, matching: find.text(en.subtaskMenuDetach)),
      findsOneWidget,
    );
    await tap(tester, find.text(en.subtaskMenuDetach));
    await tap(tester, find.text(en.taskRelationRemoveConfirm));

    expect(data.tasks.updates.single, (
      2,
      TaskChanges(
        relations: RelationChange(
          removed: {const TaskRelationRef(TaskRelationKind.parentTask, 1)},
        ),
      ),
    ));
  });
}
