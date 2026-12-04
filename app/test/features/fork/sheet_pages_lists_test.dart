import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';
import 'package:vikunja_mobile/features/accounts/presentation/account_switcher_sheet.dart';
import 'package:vikunja_mobile/features/quick_add/presentation/quick_add_help_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/open/account_picker.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/project_picker.dart';
import 'package:vikunja_mobile/features/widgets/presentation/widget_configure_page.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';
import '../widgets/widget_pages_harness.dart';

/// This fork (A2): the list pickers and the other sheets that used their
/// own sheet open as pages too: choosing a list, the widget's choices, the
/// quick-add help, the account switcher and the account for a link.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [
      sampleProject(id: 1, title: 'Shopping'),
      sampleProject(id: 2, title: 'Home'),
    ];
    data.tasks.all = [sampleTask(id: 1, title: 'Groceries')];
  });

  Future<BuildContext> pumpApp(WidgetTester tester) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now, sheetsAsPages: true);
    return tester.element(find.byType(Scaffold).first);
  }

  /// [content] is on a page of its own, its back arrow at the page's edge;
  /// the arrow closes it.
  Future<void> expectPageThenBack(WidgetTester tester, Finder content) async {
    expect(content, findsWidgets);
    final route = ModalRoute.of(tester.element(content.first))!;
    expect(route, isA<MaterialPageRoute<Object?>>());
    expect(route, isNot(isA<ModalBottomSheetRoute<Object?>>()));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(SheetPageScope), findsOneWidget);
    expect(tester.takeException(), isNull);
    final back = find.descendant(
      of: find.byType(SheetPageScope),
      matching: find.byType(BackButton),
    );
    expect(back, findsOneWidget);
    expect(tester.getTopLeft(back).dx, PageHeaderRow.leadingInset);

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byType(SheetPageScope), findsNothing);
  }

  for (final where in ['the arrow', 'the title']) {
    testWidgets('a drag that starts on $where scrolls the long quick-add '
        'help', (tester) async {
      final context = await pumpApp(tester);
      unawaited(
        showQuickAddHelp(
          context,
          mode: QuickAddMagicMode.vikunja,
          prefixes: quickAddPrefixes(QuickAddMagicMode.vikunja)!,
          now: now,
        ),
      );
      await tester.pumpAndSettle();
      final back = find.descendant(
        of: find.byType(SheetPageScope),
        matching: find.byType(BackButton),
      );
      final row = find.ancestor(of: back, matching: find.byType(PageHeaderRow));
      final before = tester.getTopLeft(row).dy;
      final from = where == 'the arrow'
          // In the arrow's overhang beside the content's padding.
          ? Offset(6, tester.getCenter(back).dy)
          : tester.getCenter(row) + const Offset(40, 0);

      await tester.dragFrom(from, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.byType(SheetPageScope), findsOneWidget);
      expect(
        row.evaluate().isEmpty || tester.getTopLeft(row).dy < before - 200,
        isTrue,
      );
    });
  }

  for (final large in [false, true]) {
    final size = large ? ' at 200 %' : '';

    testWidgets('choosing a list is a page$size', (tester) async {
      if (large) useAccessibilityExtremes(tester);
      final context = await pumpApp(tester);
      Project? picked;
      unawaited(
        pickProject(
          context,
          projects: data.projects.all,
          selectedId: 1,
        ).then((project) => picked = project),
      );
      await tester.pumpAndSettle();

      final home = find.descendant(
        of: find.byType(SheetPageScope),
        matching: find.text('Home'),
      );
      expect(home, findsOneWidget);
      await tester.tap(home);
      await tester.pumpAndSettle();
      expect(picked?.id, 2);
      expect(find.byType(SheetPageScope), findsNothing);

      unawaited(
        pickProject(context, projects: data.projects.all, selectedId: 1),
      );
      await tester.pumpAndSettle();
      await expectPageThenBack(tester, find.text('Home'));
    });

    testWidgets('the quick-add help is a page$size', (tester) async {
      if (large) useAccessibilityExtremes(tester);
      final context = await pumpApp(tester);
      unawaited(
        showQuickAddHelp(
          context,
          mode: QuickAddMagicMode.vikunja,
          prefixes: quickAddPrefixes(QuickAddMagicMode.vikunja)!,
          now: now,
        ),
      );
      await tester.pumpAndSettle();
      await expectPageThenBack(tester, find.byType(QuickAddHelpSheet));
    });

    testWidgets('the account switcher is a page$size', (tester) async {
      if (large) useAccessibilityExtremes(tester);
      final context = await pumpApp(tester);
      unawaited(showAccountSwitcher(context));
      await tester.pumpAndSettle();
      await expectPageThenBack(tester, find.byType(AccountSwitcherSheet));
    });

    testWidgets('the account for a link is a page$size', (tester) async {
      if (large) useAccessibilityExtremes(tester);
      final context = await pumpApp(tester);
      final accounts = containerOf(tester)
          .read(accountsProvider)
          .value!
          .accountsByRecency;
      String? picked;
      unawaited(pickAccount(context, accounts).then((id) => picked = id));
      await tester.pumpAndSettle();
      expect(find.byType(AccountPickerSheet), findsOneWidget);
      expect(
        ModalRoute.of(tester.element(find.byType(AccountPickerSheet))),
        isA<MaterialPageRoute<Object?>>(),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AccountPickerSheet),
          matching: find.byType(ListTile),
        ),
      );
      await tester.pumpAndSettle();
      expect(picked, accounts.single.id);

      unawaited(pickAccount(context, accounts));
      await tester.pumpAndSettle();
      await expectPageThenBack(tester, find.byType(AccountPickerSheet));
    });

    testWidgets("the widget's choices are a page$size", (tester) async {
      if (large) useAccessibilityExtremes(tester);
      final harness = WidgetPagesHarness();
      harness.host.placed.addAll({3: null});
      await harness.pump(
        tester,
        location: AppRoutes.widgetConfigure(3),
        sheetsAsPages: true,
      );
      final page = find.byType(WidgetConfigurePage);
      final kind = find.descendant(
        of: page,
        matching: find.text(en.widgetKindProject),
      );
      await tester.scrollUntilVisible(
        kind,
        200,
        scrollable: find
            .descendant(of: page, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(kind);
      await tester.pumpAndSettle();

      final garage = find.descendant(
        of: find.byType(SheetPageScope),
        matching: find.text('Garage Sale'),
      );
      expect(garage, findsOneWidget);
      await expectPageThenBack(tester, garage);

      await tester.tap(kind);
      await tester.pumpAndSettle();
      await tester.tap(garage);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: page, matching: find.text('Garage Sale')),
        findsOneWidget,
      );
    });
  }
}
