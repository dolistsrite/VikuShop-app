import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/attribute_editors.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_header.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

const _box = '<label><input type="checkbox"><span></span></label>';
const _item =
    '<li data-checked="false" data-task-id="a1" data-type="taskItem">';
const _checklist =
    '<ul data-type="taskList">$_item$_box<div><p>Filter</p></div></li></ul>';

/// This fork: the task page's rows share two edges, the icons' and the
/// text's. A filled section's heading in the card looks as the row that
/// adds to it; the description and its checklist keep the edges; the
/// headings over the cards start at the rows' icons.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    final coffee = sampleTask(id: 1, title: 'Coffee');
    final offer = sampleTask(id: 2, title: 'Offer');
    final milk = sampleTask(id: 3, title: 'Milk');
    Task bare(Task task) => task.copyWith(relatedTasks: const {});
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Coffee',
        description: '<p>Two packs</p>$_checklist',
        relatedTasks: {
          TaskRelationKind.subtask: [offer],
          TaskRelationKind.related: [milk],
        },
      ),
      offer.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [bare(coffee)],
        },
      ),
      milk.copyWith(
        relatedTasks: {
          TaskRelationKind.related: [bare(coffee)],
        },
      ),
    ];
    data.details.detailsByTask[1] = const TaskDetails(
      attachments: [
        TaskAttachment(
          id: 5,
          taskId: 1,
          name: 'receipt.pdf',
          mime: 'application/pdf',
          size: 1200,
        ),
      ],
    );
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

  /// Where an icon's glyph starts, not its box.
  double glyphLeft(WidgetTester tester, Finder icon) => tester
      .getRect(find.descendant(of: icon, matching: find.byType(RichText)).first)
      .left;

  /// The card's rows' icon and text edges, from an add row.
  (double, double) rowEdges(WidgetTester tester) {
    final row = find
        .descendant(
          of: inCard(find.byType(AddAttributeLine)),
          matching: find.byType(DetailPageRow),
        )
        .first;
    return (
      glyphLeft(tester, find.descendant(of: row, matching: find.byType(Icon))),
      tester
          .getTopLeft(find.descendant(of: row, matching: find.byType(Text)))
          .dx,
    );
  }

  testWidgets("a filled section heading in the card has its add row's "
      "look: icon, font and text at the rows' edges", (tester) async {
    await openDetail(tester, 'Coffee');
    final (iconEdge, textEdge) = rowEdges(tester);
    final rowFont = tester
        .widget<Text>(
          find
              .descendant(
                of: inCard(find.byType(DetailPageRow)).first,
                matching: find.byType(Text),
              )
              .first,
        )
        .style
        ?.fontSize;

    for (final (title, icon) in [
      (en.taskDetailDescription, Icons.notes),
      (en.taskDetailAttachments, Icons.attach_file),
      (en.taskDetailRelatedTasks, Icons.account_tree_outlined),
    ]) {
      final heading = find.ancestor(
        of: inCard(find.text(title)),
        matching: find.byType(DetailSectionHeader),
      );
      expect(heading, findsOneWidget, reason: title);
      final text = find.descendant(of: heading, matching: find.text(title));
      expect(tester.getTopLeft(text).dx, textEdge, reason: title);
      expect(tester.widget<Text>(text).style?.fontSize, rowFont, reason: title);
      expect(
        glyphLeft(
          tester,
          find.descendant(of: heading, matching: find.byIcon(icon)),
        ),
        iconEdge,
        reason: title,
      );
      expect(tester.getSize(heading).height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets("the description at the text edge, its checklist's box in "
      'the icon column', (tester) async {
    await openDetail(tester, 'Coffee');
    final (_, textEdge) = rowEdges(tester);
    final rowIcon = tester.getRect(
      find
          .descendant(
            of: inCard(find.byType(AddAttributeLine)),
            matching: find.byType(RichText),
          )
          .first,
    );

    expect(
      tester.getTopLeft(inCard(find.text('Two packs', findRichText: true))).dx,
      textEdge,
    );
    expect(
      tester.getTopLeft(inCard(find.text('Filter', findRichText: true))).dx,
      textEdge,
    );
    // Centred where the rows' icons are centred.
    final boxGlyph = tester.getRect(
      find
          .descendant(
            of: inCard(find.byIcon(Icons.check_box_outline_blank)),
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(boxGlyph.center.dx, closeTo(rowIcon.center.dx, 0.01));
  });

  testWidgets("the kinds of relations in the card start at the rows' "
      'icons', (tester) async {
    await openDetail(tester, 'Coffee');
    final (iconEdge, _) = rowEdges(tester);

    expect(
      tester.getTopLeft(inCard(find.text(en.taskRelationRelated))).dx,
      iconEdge,
    );
  });

  testWidgets("the headings over the cards start at the rows' icons", (
    tester,
  ) async {
    await openDetail(tester, 'Coffee');
    final (iconEdge, _) = rowEdges(tester);
    // 1 dp further in than the icons' boxes: a title's ink starts about
    // 1 dp into its box, the icons' 2 dp into theirs (#55).
    expect(
      tester.getTopLeft(inSheet(find.text(en.taskDetailSubtasks))).dx,
      iconEdge + 1,
    );

    await tester.tap(inSheet(find.text('Offer')));
    await tester.pumpAndSettle();
    final parent = find.descendant(
      of: find.byType(RelationRow),
      matching: find.byIcon(Icons.subdirectory_arrow_left),
    );
    expect(
      tester.getTopLeft(inSheet(find.text(en.taskDetailParentTask))).dx,
      glyphLeft(tester, parent) + 1,
    );
    expect(glyphLeft(tester, parent), iconEdge);
  });
}
