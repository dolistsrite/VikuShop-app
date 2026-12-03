import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

const _box = '<label><input type="checkbox"><span></span></label>';
const _item =
    '<li data-checked="false" data-task-id="a1" data-type="taskItem">';
const _checklist =
    '<ul data-type="taskList">$_item$_box<div><p>Filter</p></div></li></ul>';

/// This fork: the values of the task page's property rows in one style
/// (plain weight, onSurface, the rows' size), colour only as the due
/// date's signal; the subtasks' count at the values' end; the card's line
/// close under a closing checklist.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  Task offer() => sampleTask(id: 2, title: 'Offer');

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Coffee',
        description: '<p>Two packs</p>$_checklist',
        due: DateTime(2026, 10, 12, 9, 30),
        start: DateTime(2026, 10, 11, 8),
        priority: TaskPriority.urgent,
        assignees: const [User(id: 7, username: 'alice', name: 'Alice')],
        relatedTasks: {
          TaskRelationKind.subtask: [offer()],
        },
      ),
      offer(),
    ];
  });

  Future<void> openDetail(WidgetTester tester, String title) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2400));
    await pumpSignedInApp(tester, sync: data, now: now, simpleDetailPage: true);
    // Through the page itself: a done task is out of the list's view.
    final context = containerOf(tester)
        .read(appRouterProvider)
        .routerDelegate
        .navigatorKey
        .currentContext!;
    unawaited(
      showTaskDetail(
        context,
        task: data.tasks.all.firstWhere((task) => task.title == title),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder matching) =>
      find.descendant(of: find.byType(TaskDetailSheet), matching: matching);

  /// The value text of the property row named [name]: its last text.
  Finder valueOf(String name) => find
      .descendant(
        of: find
            .ancestor(of: inSheet(find.text(name)), matching: find.byType(Row))
            .first,
        matching: find.byType(RichText),
      )
      .last;

  TextStyle drawnStyle(WidgetTester tester, Finder text) =>
      tester.renderObject<RenderParagraph>(text).text.style!;

  testWidgets('every value is drawn in one style: plain, onSurface, the '
      "rows' size", (tester) async {
    await openDetail(tester, 'Coffee');
    final colors = Theme.of(tester.element(find.byType(TaskDetailSheet)))
        .colorScheme;

    final values = {
      'start': valueOf(en.taskDetailRowStart),
      'due': valueOf(en.taskDetailRowDue),
      'priority': inSheet(find.text(en.priorityUrgent, findRichText: true)),
      'assignee': inSheet(find.text('Alice', findRichText: true)),
    };
    final sizes = <double?>{};
    for (final MapEntry(key: name, value: finder) in values.entries) {
      expect(finder, findsOneWidget, reason: name);
      final style = drawnStyle(tester, finder);
      expect(
        style.fontWeight ?? FontWeight.normal,
        FontWeight.normal,
        reason: name,
      );
      expect(style.color, colors.onSurface, reason: name);
      sizes.add(style.fontSize);
    }
    expect(sizes, hasLength(1));
  });

  for (final (tone, due, done) in [
    ('overdue', DateTime(2026, 10, 9, 9), false),
    ('due today', DateTime(2026, 10, 10, 18), false),
    ('done', DateTime(2026, 10, 9, 9), true),
  ]) {
    testWidgets('the due date alone signals by its colour: $tone', (
      tester,
    ) async {
      data.tasks.all = [
        sampleTask(id: 1, title: 'Coffee', due: due, done: done),
      ];
      await openDetail(tester, 'Coffee');
      final colors = Theme.of(tester.element(find.byType(TaskDetailSheet)))
          .colorScheme;

      final style = drawnStyle(tester, valueOf(en.taskDetailRowDue));
      expect(style.fontWeight ?? FontWeight.normal, FontWeight.normal);
      expect(style.color, switch (tone) {
        'overdue' => colors.error,
        // As the list's due badge has today.
        'due today' => colors.primary,
        _ => colors.onSurfaceVariant,
      });
      // This fork (#76): an overdue date's icon in its red too, the
      // others' in the names' primary.
      final icon = tester.widget<Icon>(
        find
            .descendant(
              of: find
                  .ancestor(
                    of: inSheet(find.text(en.taskDetailRowDue)),
                    matching: find.byType(Row),
                  )
                  .first,
              matching: find.byType(Icon),
            )
            .first,
      );
      expect(
        icon.icon,
        tone == 'overdue' ? Icons.error_outline : Icons.calendar_today_outlined,
      );
      expect(icon.color, tone == 'overdue' ? colors.error : colors.primary);
    });
  }

  testWidgets("the subtasks' count ends where the rows' values end", (
    tester,
  ) async {
    await openDetail(tester, 'Coffee');

    final count = inSheet(find.text(en.taskDetailSubtasksDone(0, 1)));
    expect(count, findsOneWidget);
    expect(
      tester.getTopRight(count).dx,
      tester.getTopRight(valueOf(en.taskDetailRowDue)).dx,
    );
  });

  testWidgets("the card's line follows 12 dp under a closing checklist, "
      "where its box's 48 dp target ends", (tester) async {
    await openDetail(tester, 'Coffee');

    final description = inSheet(find.byKey(const ValueKey('description'))).last;
    final last = inSheet(find.text('Filter', findRichText: true));
    expect(
      tester.getBottomLeft(description).dy - tester.getBottomLeft(last).dy,
      12,
    );
    final line = find
        .descendant(
          of: inSheet(find.byKey(const ValueKey('detail-card'))),
          matching: find.byType(SectionCardDivider),
        )
        .evaluate()
        .map(
          (element) => (element.renderObject! as RenderBox)
              .localToGlobal(Offset.zero)
              .dy,
        )
        .where((top) => top >= tester.getBottomLeft(last).dy)
        .reduce((a, b) => a < b ? a : b);
    expect(line - tester.getBottomLeft(last).dy, 12);
    final box = find.ancestor(
      of: inSheet(find.byIcon(Icons.check_box_outline_blank)),
      matching: find.byType(InkResponse),
    );
    expect(tester.getSize(box.last), const Size(48, 48));
    // Neither over the line nor short of it.
    expect(tester.getBottomLeft(box.last).dy, line);
  });

  testWidgets('a description of text alone keeps its 16 dp under it', (
    tester,
  ) async {
    data.tasks.all = [
      sampleTask(id: 1, title: 'Coffee', description: '<p>Two packs</p>'),
    ];
    await openDetail(tester, 'Coffee');

    final description = inSheet(find.byKey(const ValueKey('description'))).last;
    final text = inSheet(find.text('Two packs', findRichText: true));
    expect(
      tester.getBottomLeft(description).dy - tester.getBottomLeft(text).dy,
      16,
    );
  });
}
