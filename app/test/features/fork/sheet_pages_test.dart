import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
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
