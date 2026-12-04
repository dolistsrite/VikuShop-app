import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';
import 'package:vikunja_mobile/app/widgets/sheet_title.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/reaction_picker.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/label_picker.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/add_relation_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/label_user_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#21, #61): what upstream shows in a sheet from below opens
/// as a page of its own, its title row led by a back arrow; no slide on
/// Android, iOS keeps its slide and the swipe back.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  final aldi = sampleLabel(id: 1, title: 'Aldi');
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    data.tasks.all = [
      sampleTask(id: 1, title: 'Groceries'),
      sampleTask(id: 2, title: 'Bakery'),
    ];
    data.tasks.knownLabels[aldi.id] = aldi;
  });

  Future<void> openTask(WidgetTester tester, {Size size = phoneSize}) async {
    usePhoneSurface(tester, logicalSize: size);
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      sheetsAsPages: true,
      overrides: [
        labelRepositoryProvider.overrideWithValue(
          FakeLabelRepository(labels: [aldi]),
        ),
      ],
    );
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();
  }

  Finder inDetail(Finder matching) => find.descendant(
    of: find.byType(TaskDetailSheet).last,
    matching: matching,
  );

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openRelations(WidgetTester tester) => tapVisible(
    tester,
    inDetail(
      find.descendant(
        of: find.byKey(const ValueKey('add-relation')),
        matching: find.byType(DetailPageRow),
      ),
    ),
  );

  Future<void> openLabels(WidgetTester tester) async {
    unawaited(
      pickLabels(
        tester.element(find.byType(TaskDetailSheet).last),
        selected: const [],
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The route [content] is on.
  ModalRoute<Object?> routeOf(WidgetTester tester, Finder content) =>
      ModalRoute.of(tester.element(content))!;

  void expectPage(WidgetTester tester, Finder content) {
    expect(content, findsOneWidget);
    final route = routeOf(tester, content);
    expect(route, isA<MaterialPageRoute<Object?>>());
    expect(route, isNot(isA<ModalBottomSheetRoute<Object?>>()));
    expect(find.byType(BottomSheet), findsNothing);
    expect(
      find.ancestor(of: content, matching: find.byType(SheetPageScope)),
      findsOneWidget,
    );
    // The whole width of a phone, from the top.
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(tester.getSize(content).width, screen.width);
    expect(tester.getTopLeft(content).dy, lessThan(40));
  }

  Finder backIn(Finder content) =>
      find.descendant(of: content, matching: find.byType(BackButton));

  const bothPlatforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  testWidgets('the relation dialog is a page; its back arrow closes '
      'it', (tester) async {
    await openTask(tester);
    await openRelations(tester);

    final picker = find.byType(AddRelationSheet);
    expectPage(tester, picker);
    expect(
      find.descendant(
        of: picker,
        matching: find.text(en.taskDetailAddRelation),
      ),
      findsOneWidget,
    );
    expect(backIn(picker), findsOneWidget);

    await tester.tap(backIn(picker));
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(find.byType(TaskDetailSheet), findsOneWidget);
  }, variant: bothPlatforms);

  testWidgets('the label picker is a page with its back arrow and Done '
      'over its search field', (tester) async {
    await openTask(tester);
    await openLabels(tester);

    final picker = find.byType(LabelPicker);
    expectPage(tester, picker);
    final back = backIn(picker);
    final done = find.descendant(
      of: picker,
      matching: find.text(en.pickerDone),
    );
    expect(back, findsOneWidget);
    // Both over the search field, where the keyboard cannot cover them
    // (the test font is too wide for one line at this width).
    final field = find.descendant(of: picker, matching: find.byType(TextField));
    expect(
      tester.getBottomLeft(back).dy,
      lessThanOrEqualTo(tester.getTopLeft(field).dy),
    );
    expect(
      tester.getBottomLeft(done).dy,
      lessThanOrEqualTo(tester.getTopLeft(field).dy),
    );

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(find.byType(TaskDetailSheet), findsOneWidget);
  }, variant: bothPlatforms);

  testWidgets('on iOS a swipe from the edge goes back', (tester) async {
    await openTask(tester);
    await openRelations(tester);
    final picker = find.byType(AddRelationSheet);
    expect(picker, findsOneWidget);

    await tester.timedDragFrom(
      const Offset(5, 400),
      const Offset(300, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(picker, findsNothing);
    expect(find.byType(TaskDetailSheet), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('with the keyboard up the page shrinks above it once, its '
      'title row in view', (tester) async {
    await openTask(tester);
    await openRelations(tester);
    final picker = find.byType(AddRelationSheet);
    final before = tester.getRect(picker);

    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final after = tester.getRect(picker);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    // Exactly above the keyboard (300 logical pixels), not twice as far.
    expect(after.bottom, closeTo(screen.height - 300, 1));
    expect(after.top, before.top);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with the keyboard up the last rows still scroll into view '
      'above it', (tester) async {
    data.tasks.all = [
      sampleTask(id: 1, title: 'Groceries'),
      // Done, so that the overview stays short; the dialog shows them.
      for (var id = 2; id < 30; id++)
        sampleTask(id: id, title: 'Item $id', done: true),
    ];
    await openTask(tester);
    await openRelations(tester);
    final picker = find.byType(AddRelationSheet);
    await tester.tap(
      find.descendant(of: picker, matching: find.byType(Switch)),
    );
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final list = find.descendant(of: picker, matching: find.byType(Scrollable));
    await tester.drag(list.first, const Offset(0, -2000));
    await tester.pumpAndSettle();

    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final rows = tester
        .widgetList<Text>(
          find.descendant(of: picker, matching: find.byType(Text)),
        )
        .map((text) => text.data)
        .whereType<String>()
        .where((title) => title.startsWith('Item '))
        .toList();
    final last = find.descendant(of: picker, matching: find.text(rows.last));
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(screen.height - 300));
  });

  testWidgets('every page has the same title row: the arrow at 4 dp, the '
      'title at 56 dp, 48 dp tall', (tester) async {
    await openTask(tester);

    Future<(double, double, double)> rowOn(Future<void> Function() open) async {
      await open();
      final back = find.byType(BackButton).last;
      final title = find
          .ancestor(of: back, matching: find.byType(PageHeaderRow))
          .first;
      final heading = find.descendant(
        of: title,
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.header == true,
        ),
      );
      final result = (
        tester.getTopLeft(back).dx,
        tester.getTopLeft(heading.first).dx,
        tester.getSize(title).height,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(back);
      await tester.pumpAndSettle();
      return result;
    }

    final detail = tester.element(find.byType(TaskDetailSheet).last);
    // A picker with a PickerHeader and Done.
    final picker = await rowOn(() async {
      unawaited(pickLabels(detail, selected: const []));
      await tester.pumpAndSettle();
    });
    // A sheet with only a SheetTitle, inside its list's 16 dp padding.
    final titleOnly = await rowOn(() async {
      unawaited(pickReaction(detail));
      await tester.pumpAndSettle();
    });
    // The relation dialog.
    final relation = await rowOn(() => openRelations(tester));

    for (final row in [picker, titleOnly, relation]) {
      expect(row.$1, PageHeaderRow.leadingInset);
      expect(row.$2, PageHeaderRow.titleInset);
      expect(row.$3, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('the back arrow of a title-only page is tapped where it is '
      'drawn, and a screen reader finds it there', (tester) async {
    final semantics = tester.ensureSemantics();
    await openTask(tester);
    unawaited(pickReaction(tester.element(find.byType(TaskDetailSheet).last)));
    await tester.pumpAndSettle();

    final back = find.byType(BackButton).last;
    final rect = tester.getRect(back);
    expect(rect.left, PageHeaderRow.leadingInset);
    // Where a screen reader's focus is drawn, in logical pixels.
    final node = tester.getSemantics(back);
    var onScreen = node.rect;
    for (SemanticsNode? at = node; at != null; at = at.parent) {
      if (at.transform case final transform?) {
        onScreen = MatrixUtils.transformRect(transform, onScreen);
      }
    }
    onScreen = Rect.fromLTRB(
      onScreen.left / tester.view.devicePixelRatio,
      onScreen.top / tester.view.devicePixelRatio,
      onScreen.right / tester.view.devicePixelRatio,
      onScreen.bottom / tester.view.devicePixelRatio,
    );
    expect(onScreen.left, closeTo(rect.left, 0.5));
    expect(onScreen.width, greaterThanOrEqualTo(48));
    // A tap 2 dp inside its left edge, outside the content's padding box.
    await tester.tapAt(rect.centerLeft + const Offset(2, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SheetPageScope), findsNothing);
    semantics.dispose();
  });

  /// A long page with only a title, in its list's 16 dp padding, as
  /// [direction] reads.
  Future<void> openLongPage(
    WidgetTester tester, {
    TextDirection direction = TextDirection.ltr,
  }) async {
    await openTask(tester);
    unawaited(
      showSheetPage<void>(
        tester.element(find.byType(TaskDetailSheet).last),
        builder: (_) => Directionality(
          textDirection: direction,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SheetTitle('A long page'),
              for (var i = 0; i < 60; i++) ListTile(title: Text('Line $i')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (where, start) in [
    ('the arrow', const Offset(6, 0)),
    ('the title', const Offset(80, 0)),
  ]) {
    testWidgets('a drag that starts on $where scrolls the page', (
      tester,
    ) async {
      await openLongPage(tester);
      final back = find.byType(BackButton).last;
      final from = Offset(start.dx, tester.getCenter(back).dy);
      final before = tester.getTopLeft(find.text('Line 10')).dy;

      await tester.dragFrom(from, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.byType(SheetPageScope), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Line 10')).dy,
        lessThan(before - 200),
      );
    });
  }

  testWidgets('right to left, the arrow is 4 dp from the right edge', (
    tester,
  ) async {
    await openLongPage(tester, direction: TextDirection.rtl);
    final back = find.byType(BackButton).last;
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

    expect(
      tester.getRect(back).right,
      closeTo(screen.width - PageHeaderRow.leadingInset, 0.5),
    );
    final title = find.text('A long page');
    expect(
      tester.getRect(title).right,
      closeTo(screen.width - PageHeaderRow.titleInset, 0.5),
    );
    await tester.tapAt(tester.getCenter(back) + const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SheetPageScope), findsNothing);
  });

  testWidgets('at 200 % text both pages lay out without overflow', (
    tester,
  ) async {
    useAccessibilityExtremes(tester);
    await openTask(tester, size: const Size(400, 2000));

    await openRelations(tester);
    expect(tester.takeException(), isNull);
    expect(backIn(find.byType(AddRelationSheet)), findsOneWidget);
    await tester.tap(backIn(find.byType(AddRelationSheet)));
    await tester.pumpAndSettle();

    await openLabels(tester);
    expect(tester.takeException(), isNull);
    expect(
      find.descendant(
        of: find.byType(LabelPicker),
        matching: find.text(en.pickerDone),
      ),
      findsOneWidget,
    );
  });

  testWidgets("on a tablet the page keeps a sheet's readable width", (
    tester,
  ) async {
    await openTask(tester, size: const Size(1280, 900));
    await openRelations(tester);

    final picker = find.byType(AddRelationSheet);
    expect(tester.getSize(picker).width, lessThanOrEqualTo(640));
    expect(tester.getCenter(picker).dx, closeTo(640, 1));
  });

  testWidgets('without the switch, as upstream, a sheet from below', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();
    await openRelations(tester);

    final picker = find.byType(AddRelationSheet);
    expect(routeOf(tester, picker), isA<ModalBottomSheetRoute<Object?>>());
    expect(backIn(picker), findsNothing);
  });
}
