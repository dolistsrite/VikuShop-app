import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/attribute_editors.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: the task page sets an empty end date as it does the start
/// date (#64), and a new start on a task without an end ends it on the
/// following Sunday at 23:59 while that setting is on (#65); removing the
/// start takes such an end along, whether the setting is on or not (#73).
void main() {
  // A Saturday.
  final now = DateTime(2026, 10, 10, 12);
  final sunday = DateTime(2026, 10, 11, 23, 59);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    data.tasks.all = [sampleTask(id: 1, title: 'Offer')];
  });

  Future<void> openDetail(
    WidgetTester tester, {
    required bool autoEndOnSunday,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      autoEndOnSunday: autoEndOnSunday,
    );
    await tester.tap(find.text('Offer').first);
    await tester.pumpAndSettle();
  }

  Finder addRow(String label) => find.descendant(
    of: find.byType(TaskDetailSheet),
    matching: find.widgetWithText(AddAttributeRow, label),
  );

  /// The option sheet over the detail.
  Finder over(Finder finder) => find.descendant(
    of: find
        .byWidgetPredicate(
          (widget) => widget is Dialog || widget is BottomSheet,
        )
        .last,
    matching: finder,
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the empty end row sets the end date in place', (tester) async {
    await openDetail(tester, autoEndOnSunday: false);

    await tap(tester, addRow(en.taskDetailRowEnd));
    expect(over(find.text(en.taskDetailEndDate)), findsOneWidget);
    await tap(tester, over(find.text(en.shortcutToday)));

    final (id, changes) = data.tasks.updates.single;
    expect(id, 1);
    expect(changes.startDate, isNull);
    expect(changes.endDate, isNotNull);
    expect(changes.endDate, isNot(const DateChange.clear()));
    expect(addRow(en.taskDetailRowEnd), findsNothing);
  });

  testWidgets('a new start ends the task on the following Sunday, and Undo '
      'takes both back', (tester) async {
    await openDetail(tester, autoEndOnSunday: true);

    await tap(tester, addRow(en.taskDetailRowStart));
    await tap(tester, over(find.text(en.shortcutToday)));

    expect(data.tasks.updates, [
      (
        1,
        TaskChanges(
          startDate: DateChange.set(now.toUtc()),
          endDate: DateChange.set(sunday.toUtc()),
        ),
      ),
    ]);
    expect(addRow(en.taskDetailRowEnd), findsNothing);
    // This fork (#68): the snackbar names both.
    expect(
      find.text(
        en.taskStartAndEndDateChanged(
          'Oct 10, 2026 12:00 PM',
          'Oct 11, 2026 11:59 PM',
        ),
      ),
      findsOneWidget,
    );

    await tap(tester, find.text(en.undo));
    expect(data.tasks.updates.last, (
      1,
      const TaskChanges(
        startDate: DateChange.clear(),
        endDate: DateChange.clear(),
      ),
    ));
  });

  testWidgets('an end that is set stays', (tester) async {
    final end = DateTime(2026, 10, 20, 18);
    data.tasks.all = [sampleTask(id: 1, title: 'Offer', end: end)];
    await openDetail(tester, autoEndOnSunday: true);

    await tap(tester, addRow(en.taskDetailRowStart));
    await tap(tester, over(find.text(en.shortcutToday)));

    expect(data.tasks.updates, [
      (1, TaskChanges(startDate: DateChange.set(now.toUtc()))),
    ]);
  });

  testWidgets('with the setting off a start comes alone', (tester) async {
    await openDetail(tester, autoEndOnSunday: false);

    await tap(tester, addRow(en.taskDetailRowStart));
    await tap(tester, over(find.text(en.shortcutToday)));

    expect(data.tasks.updates, [
      (1, TaskChanges(startDate: DateChange.set(now.toUtc()))),
    ]);
    expect(
      find.text(en.taskStartDateChanged('Oct 10, 2026 12:00 PM')),
      findsOneWidget,
    );
  });

  group('removing the start (#73)', () {
    final start = DateTime(2026, 10, 7, 9);
    // The Sunday after the start, as #65 sets it.
    final autoEnd = DateTime(2026, 10, 11, 23, 59);

    Future<void> removeStart(WidgetTester tester) async {
      await tap(
        tester,
        find.descendant(
          of: find.byType(TaskDetailSheet),
          matching: find.text(en.taskDetailRowStart),
        ),
      );
      await tap(tester, over(find.text(en.taskEditClearStartDate)));
    }

    for (final setting in [true, false]) {
      testWidgets('takes the automatic end along in one write, Undo puts '
          'both back (setting ${setting ? 'on' : 'off'})', (tester) async {
        data.tasks.all = [
          sampleTask(id: 1, title: 'Offer', start: start, end: autoEnd),
        ];
        await openDetail(tester, autoEndOnSunday: setting);

        await removeStart(tester);

        expect(data.tasks.updates, [
          (
            1,
            const TaskChanges(
              startDate: DateChange.clear(),
              endDate: DateChange.clear(),
            ),
          ),
        ]);
        expect(find.text(en.taskDetailStartAndEndDateRemoved), findsOneWidget);
        expect(addRow(en.taskDetailRowEnd), findsOneWidget);

        await tap(tester, find.text(en.undo));
        expect(data.tasks.updates.last, (
          1,
          TaskChanges(
            startDate: DateChange.set(start.toUtc()),
            endDate: DateChange.set(autoEnd.toUtc()),
          ),
        ));
        expect(addRow(en.taskDetailRowEnd), findsNothing);
        expect(addRow(en.taskDetailRowStart), findsNothing);
      });
    }

    testWidgets('leaves an end set by hand', (tester) async {
      final end = DateTime(2026, 10, 11, 18);
      data.tasks.all = [
        sampleTask(id: 1, title: 'Offer', start: start, end: end),
      ];
      await openDetail(tester, autoEndOnSunday: true);

      await removeStart(tester);

      expect(data.tasks.updates, [
        (1, const TaskChanges(startDate: DateChange.clear())),
      ]);
      expect(find.text(en.taskDetailStartDateRemoved), findsOneWidget);
      expect(addRow(en.taskDetailRowEnd), findsNothing);

      await tap(tester, find.text(en.undo));
      expect(data.tasks.updates.last, (
        1,
        TaskChanges(startDate: DateChange.set(start.toUtc())),
      ));
    });
  });
}
