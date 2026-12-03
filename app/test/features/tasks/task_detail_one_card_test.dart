import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/attribute_editors.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_header.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/favourite_button.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../a11y/sweep_harness.dart' show routerOf;
import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: the task page shows one card from the first property to the
/// comments, with the card's thin line between every two of its rows.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(id: 1, title: 'Bare task'),
      sampleTask(
        id: 2,
        title: 'Coffee',
        due: DateTime(2026, 10, 12, 9),
        labels: [sampleLabel(id: 1, title: 'Aldi')],
        description: '<p>Two packs</p>',
      ),
    ];
  });

  Future<void> openDetail(WidgetTester tester, String title) async {
    // Tall enough for the whole page, which builds its rows lazily.
    usePhoneSurface(tester, logicalSize: const Size(360, 2400));
    await pumpSignedInApp(tester, sync: data, now: now, simpleDetailPage: true);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder matching) =>
      find.descendant(of: find.byType(TaskDetailSheet), matching: matching);
  Finder card() => inSheet(find.byKey(const ValueKey('detail-card')));
  Finder inCard(Finder matching) =>
      find.descendant(of: card(), matching: matching);
  Finder rowWithKey(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(DetailPageRow),
  );

  /// Each row of the card sits right below a line that sits right below
  /// the row before: no gap and no row without its line.
  void expectLinesBetween(WidgetTester tester, List<Finder> rows) {
    final dividers = inCard(find.byType(SectionCardDivider));
    final lines = [
      for (var i = 0; i < dividers.evaluate().length; i++)
        tester.getRect(dividers.at(i)),
    ];
    for (var i = 1; i < rows.length; i++) {
      final above = tester.getRect(rows[i - 1]);
      final below = tester.getRect(rows[i]);
      final between = lines.where(
        (line) => line.top == above.bottom && line.bottom == below.top,
      );
      expect(between, hasLength(1), reason: 'line above row $i');
    }
  }

  testWidgets('a bare task: the add rows, attachments, description, '
      'relations, following and comments in one card, a line between every '
      'two rows and none before the attachments', (tester) async {
    await openDetail(tester, 'Bare task');

    expect(card(), findsOneWidget);
    expect(inSheet(find.byType(SectionCard)), findsNWidgets(2));
    final addLine = inCard(find.byType(AddAttributeRow));
    expect(addLine, findsWidgets);
    final addRows = find.descendant(
      of: addLine,
      matching: find.byType(DetailPageRow),
    );
    expect(addRows.evaluate().length, greaterThan(3));
    final rows = [
      for (var i = 0; i < addRows.evaluate().length; i++) addRows.at(i),
      inCard(rowWithKey('add attachment')),
      inCard(rowWithKey('add-description')),
      inCard(rowWithKey('add-relation')),
      inCard(find.byKey(const ValueKey('detail-follow-row'))),
      inCard(find.byType(DetailSectionHeader)),
    ];
    for (final row in rows) {
      expect(row, findsOneWidget);
    }
    expectLinesBetween(tester, rows);
    // No line under the card's last row.
    expect(
      tester.getRect(card()).bottom,
      greaterThan(tester.getRect(rows.last).bottom),
    );
    expect(
      tester.getRect(inCard(find.byType(SectionCardDivider)).last).bottom,
      lessThan(tester.getRect(card()).bottom),
    );
  });

  testWidgets('a task with properties, a description and an attachment '
      'keeps them, their headings and the comments in the same card', (
    tester,
  ) async {
    data.details.detailsByTask[2] = const TaskDetails(
      attachments: [
        TaskAttachment(
          id: 5,
          taskId: 2,
          name: 'receipt.pdf',
          mime: 'application/pdf',
          size: 1200,
        ),
      ],
    );
    await openDetail(tester, 'Coffee');

    expect(card(), findsOneWidget);
    for (final text in [
      en.taskDetailRowDue,
      en.taskDetailLabels,
      en.taskDetailAttachments,
      'receipt.pdf',
      en.taskDetailDescription,
      'Two packs',
      en.commentsHeading,
    ]) {
      expect(inCard(find.text(text)), findsWidgets, reason: text);
    }
    final headings = inCard(find.byType(DetailSectionHeader));
    expect(headings, findsNWidgets(3));
    // A line between every two property rows, set or not, in one order
    // (this fork, #48), and the attachments' heading after them, without a
    // gap.
    final propertyRows = inCard(
      find.byWidgetPredicate(
        (widget) =>
            widget is AddAttributeRow ||
            widget.runtimeType.toString() == '_Attribute',
      ),
    );
    final ordered =
        [
          for (var i = 0; i < propertyRows.evaluate().length; i++)
            propertyRows.at(i),
        ]..sort(
          (a, b) => tester.getTopLeft(a).dy.compareTo(tester.getTopLeft(b).dy),
        );
    expect(ordered.length, greaterThan(3));
    expectLinesBetween(tester, [...ordered, headings.first]);
  });

  testWidgets('no pen under the star: the title is the way to Edit, '
      'announced as a button with the hint', (tester) async {
    final semantics = tester.ensureSemantics();
    await openDetail(tester, 'Bare task');

    expect(inSheet(find.byTooltip(en.taskEdit)), findsNothing);
    expect(inSheet(find.byIcon(Icons.edit_outlined)), findsNothing);
    expect(inSheet(find.byType(FavouriteButton)), findsOneWidget);
    final node = tester.getSemantics(inSheet(find.text('Bare task')));
    expect(node.hint, en.taskEdit);
    expect(node.flagsCollection.isButton, isTrue);

    await tester.tap(inSheet(find.text('Bare task')));
    await tester.pumpAndSettle();
    expect(
      routerOf(tester).routerDelegate.state.matchedLocation,
      AppRoutes.taskEdit(1),
    );
    semantics.dispose();
  });
}
