import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/label_picker.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/add_relation_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/label_user_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/server_connections.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#83, #85): a subtask row's ⋮ opens a dense drop-down at the
/// button with Set start, Set end, Change labels, Move to another task,
/// Make it a task of its own and, after a divider and in red, Delete; the
/// parent row on a subtask's page keeps only Make it a task of its own, as
/// a menu of one. Move picks the new parent on a page of its own.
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
    bool dateOnly = false,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      autoEndOnSunday: autoEndOnSunday,
      dateOnly: dateOnly,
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
    final sheets = find
        .byType(BottomSheet, skipOffstage: false)
        .evaluate()
        .length;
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
        en.subtaskMenuStart,
        en.subtaskMenuDueFork,
        en.subtaskMenuEnd,
        en.subtaskMenuLabels,
        en.subtaskMenuMove,
        en.subtaskMenuDetach,
        en.subtaskMenuDelete,
      ],
    );
    // Delete after a divider, in the error colour, icon and text.
    final colors = Theme.of(tester.element(items.first)).colorScheme;
    expect(find.byType(PopupMenuDivider), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(PopupMenuDivider)).dy,
      greaterThan(tester.getTopLeft(find.text(en.subtaskMenuDetach)).dy),
    );
    final delete = find.ancestor(
      of: find.text(en.subtaskMenuDelete),
      matching: find.byType(PopupMenuItem<int>),
    );
    expect(
      tester
          .widget<Text>(
            find.descendant(of: delete, matching: find.byType(Text)),
          )
          .style
          ?.color,
      colors.error,
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(of: delete, matching: find.byType(Icon)),
          )
          .color,
      colors.error,
    );
    // A drop-down by the button, not a sheet from below.
    expect(
      find.byType(BottomSheet, skipOffstage: false).evaluate(),
      hasLength(sheets),
    );
    final menuTop = tester.getTopLeft(items.first).dy;
    expect(
      (menuTop - tester.getTopLeft(button).dy).abs(),
      lessThan(kMinInteractiveDimension * 2),
    );
  });

  testWidgets('the menu is dense: 40 dp rows, one line each, no wider than '
      'its longest entry needs', (tester) async {
    await openTask(tester, 'Groceries');
    await tap(tester, menuButton('Milk'));

    final items = find.byType(PopupMenuItem<int>);
    for (final element in items.evaluate()) {
      expect(tester.getSize(find.byWidget(element.widget)).height, 40);
    }
    final longest = find.text(en.subtaskMenuMove);
    final line = tester.getSize(find.text(en.subtaskMenuStart)).height;
    expect(tester.getSize(longest).height, line);
    // Its 12 dp edges, the icon and its gap, and less than a 56 dp step
    // of the menu's width.
    final menuWidth = tester.getSize(items.first).width;
    expect(
      menuWidth,
      lessThan(tester.getSize(longest).width + 12 + 20 + 12 + 12 + 56),
    );
  });

  testWidgets('at 2x text the entries grow and stay whole on the screen', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openTask(tester, 'Groceries');
    await tap(tester, menuButton('Milk'));

    expect(tester.takeException(), isNull);
    for (final element in find.byType(PopupMenuItem<int>).evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      expect(rect.height, greaterThanOrEqualTo(40));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(400));
    }
  });

  testWidgets('at 2x text the move page lays out without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openTask(tester, 'Groceries');

    await choose(tester, 'Milk', en.subtaskMenuMove);

    expect(tester.takeException(), isNull);
    expect(find.text(en.subtaskMoveTitle), findsOneWidget);
    expect(find.text('Bakery'), findsWidgets);
  });

  testWidgets('Delete asks first; Cancel deletes nothing', (tester) async {
    await openTask(tester, 'Groceries', trash: true);

    await choose(tester, 'Milk', en.subtaskMenuDelete);
    expect(find.text(en.taskDeleteDialogTitle), findsOneWidget);
    await tap(tester, find.text(en.taskDeleteDialogCancel));

    expect(data.tasks.writes, isEmpty);
    expect(inSheet(find.text('Milk')), findsOneWidget);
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

  // This fork (#145).
  testWidgets("Set due date sets the subtask's due date at 23:59 in the day "
      'mode', (tester) async {
    await openTask(tester, 'Groceries', dateOnly: true);

    await choose(tester, 'Milk', en.subtaskMenuDueFork);
    expect(over(find.text(en.taskDetailDueDate)), findsOneWidget);
    await tap(tester, over(find.text(en.shortcutTomorrow)));

    final (id, changes) = data.tasks.updates.single;
    expect(id, 2);
    expect(changes.startDate, isNull);
    expect(
      changes.dueDate,
      DateChange.set(DateTime(2026, 10, 11, 23, 59).toUtc()),
    );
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

  testWidgets('Move picks on a page of its own, the search at its top, '
      'only tasks without a parent, then swaps the parent in one write and '
      'says where', (tester) async {
    await openTask(tester, 'Groceries');
    final sheets = find
        .byType(BottomSheet, skipOffstage: false)
        .evaluate()
        .length;

    await choose(tester, 'Milk', en.subtaskMenuMove);
    final picker = find.byType(AddRelationSheet);
    expect(picker, findsOneWidget);
    // A page with an app bar, no sheet from below.
    expect(
      find.byType(BottomSheet, skipOffstage: false).evaluate(),
      hasLength(sheets),
    );
    // Its title row names it, after a back arrow (a page of its own).
    expect(
      find.ancestor(of: picker, matching: find.byType(SheetPageScope)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: picker, matching: find.text(en.subtaskMoveTitle)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: picker, matching: find.byType(BackButton)),
      findsOneWidget,
    );
    // The search field above the list, outside its scrolling.
    final field = find.descendant(of: picker, matching: find.byType(TextField));
    expect(
      find.ancestor(of: field, matching: find.byType(ListView)),
      findsNothing,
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
    expect(find.byType(AddRelationSheet), findsNothing);
    expect(find.text(en.subtaskMoved('Bakery')), findsOneWidget);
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
