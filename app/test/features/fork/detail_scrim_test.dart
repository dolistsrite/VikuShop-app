import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#80): at full height a task's details and the new task sheet
/// are a page of their own. Their surface reaches under the status bar,
/// where the dimmed barrier behind a sheet used to show as a grey bar, and
/// they cannot be dragged away by mistake.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    data.tasks.all = [sampleTask(id: 1, title: 'Groceries')];
  });

  /// A phone with a 24 dp status bar and a 16 dp navigation bar.
  Future<void> pumpApp(WidgetTester tester) async {
    usePhoneSurface(tester);
    tester.view.padding = const FakeViewPadding(top: 72, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 72, bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      fullHeightTaskDetail: true,
    );
  }

  /// The colour shown at [point]'s top edge: the sheet's surface where the
  /// sheet covers it, else the barrier's.
  void expectSheetUnderStatusBar(WidgetTester tester, Finder content) {
    final sheet = find.ancestor(
      of: content,
      matching: find.byType(BottomSheet),
    );
    expect(sheet, findsOneWidget);
    // The sheet's surface from the screen's top edge, so no barrier shows
    // in the status bar.
    expect(tester.getTopLeft(sheet).dy, 0);
    // Its content below the status bar.
    expect(tester.getTopLeft(content).dy, greaterThanOrEqualTo(24));
  }

  Future<void> dragDown(WidgetTester tester, Finder content) async {
    await tester.dragFrom(
      tester.getTopLeft(content) + const Offset(180, 10),
      const Offset(0, 600),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("a task's details reach under the status bar and stay when "
      'dragged down', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();

    final detail = find.byType(TaskDetailSheet);
    expectSheetUnderStatusBar(tester, detail);

    await dragDown(tester, detail);
    expect(detail, findsOneWidget);
    expect(tester.getTopLeft(detail).dy, greaterThanOrEqualTo(24));
    expect(tester.getTopLeft(detail).dy, lessThan(100));
  });

  testWidgets('the new task sheet reaches under the status bar and stays '
      'when dragged down', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final sheet = find.byType(NewTaskSheet);
    expectSheetUnderStatusBar(tester, sheet);

    await dragDown(tester, sheet);
    expect(sheet, findsOneWidget);
  });

  testWidgets('without full height, as upstream, the sheet keeps its '
      'barrier and its handle', (tester) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();

    final sheet = find.ancestor(
      of: find.byType(TaskDetailSheet),
      matching: find.byType(BottomSheet),
    );
    expect(tester.widget<BottomSheet>(sheet).showDragHandle, isTrue);
  });
}
