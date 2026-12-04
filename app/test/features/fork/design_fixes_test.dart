import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/app/widgets/compact_chip_target.dart';
import 'package:vikunja_mobile/core/repositories/task_lists.dart';
import 'package:vikunja_mobile/features/common/presentation/empty_state.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/edit/task_form_parts.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork's design fixes from the review of 04.12.2026 (task C).
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;
  final listView = sampleListView(id: 11, projectId: 1);
  final everything = sampleListView(
    id: 12,
    projectId: 1,
    title: 'Everything',
    position: 200,
    filter: '',
  );

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [
      sampleProject(id: 1, title: 'Work', views: [listView, everything]),
    ];
    data.tasks.all = [sampleTask(id: 1, title: 'Groceries')];
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(positions: const {1: 1}, loadedAt: now),
    );
  });

  testWidgets('#67 an empty Upcoming shows the done tick, not the start '
      "date's icon", (tester) async {
    data.tasks.all = [];
    usePhoneSurface(tester, logicalSize: const Size(360, 2000));
    await pumpSignedInApp(tester, sync: data, now: now);
    await openTab(tester, en.tabUpcoming);

    final empty = find.byType(EmptyState);
    expect(empty, findsOneWidget);
    expect(tester.widget<EmptyState>(empty).icon, Icons.task_alt);
  });

  testWidgets('#24 the compact chips above a list are 48 dp tap targets', (
    tester,
  ) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 1200));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      compactViewControls: true,
    );
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(1));
    await tester.pumpAndSettle();

    final chips = find.byWidgetPredicate(
      (widget) => widget is FilterChip || widget is ActionChip,
    );
    expect(chips, findsWidgets);
    for (final chip in chips.evaluate()) {
      final finder = find.byWidget(chip.widget);
      final target = find.ancestor(
        of: finder,
        matching: find.byType(CompactChipTarget),
      );
      final area = tester.getRect(target.first);
      expect(area.height, greaterThanOrEqualTo(48), reason: '${chip.widget}');
      expect(area.width, greaterThanOrEqualTo(48), reason: '${chip.widget}');
      // The chip itself looks as before, smaller; a tap 1 dp inside the
      // target's top edge reaches it all the same.
      expect(tester.getSize(finder).height, lessThan(48));
      final result = HitTestResult();
      WidgetsBinding.instance.hitTestInView(
        result,
        Offset(area.center.dx, area.top + 1),
        tester.view.viewId,
      );
      final chipBox = tester.renderObject(finder);
      expect(
        result.path.any((entry) => entry.target == chipBox),
        isTrue,
        reason: '${chip.widget}',
      );
    }
  });

  testWidgets("#33 #26 the title, the attribute rows' and the other rows' "
      'texts share one edge on the task page', (tester) async {
    data.tasks.all = [
      sampleTask(id: 1, title: 'Groceries', due: now, start: now),
    ];
    usePhoneSurface(tester, logicalSize: const Size(400, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      simpleDetailPage: true,
      fullHeightTaskDetail: true,
    );
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();

    Finder inDetail(String text) => find.descendant(
      of: find.byType(TaskDetailSheet),
      matching: find.text(text),
    );
    final edge = tester.getTopLeft(inDetail(en.taskDetailLabels)).dx;
    // The title beside the done circle.
    expect(tester.getTopLeft(inDetail('Groceries')).dx, edge);
    // An attribute row with a value.
    expect(tester.getTopLeft(inDetail(en.taskDetailRowStart)).dx, edge);
  });

  testWidgets('#41 the chips of a field wrap instead of running over the '
      'edge', (tester) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now, chipsWrap: true);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final chips = find.descendant(
      of: find.byType(NewTaskSheet),
      matching: find.byType(ChoiceChip),
    );
    expect(chips, findsWidgets);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final tops = <double>{};
    for (final chip in chips.evaluate()) {
      final rect = tester.getRect(find.byWidget(chip.widget));
      expect(rect.right, lessThanOrEqualTo(screen.width - 16));
      tops.add(rect.top);
    }
    // More than one line on a phone.
    expect(tops.length, greaterThan(1));
    expect(
      find.descendant(
        of: find.byType(ChipRow),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
  });

  testWidgets('#78 the compact chips above a list wrap and stay on screen, '
      'in German too', (tester) async {
    useLocale(tester, const Locale('de'));
    usePhoneSurface(tester);
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      compactViewControls: true,
    );
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(1));
    await tester.pumpAndSettle();

    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final chips = find.byWidgetPredicate(
      (widget) => widget is FilterChip || widget is ActionChip,
    );
    expect(chips, findsWidgets);
    for (final chip in chips.evaluate()) {
      final rect = tester.getRect(find.byWidget(chip.widget));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(screen.width));
    }
    expect(find.text(de.projectOptionsChip), findsOneWidget);
  });
}
