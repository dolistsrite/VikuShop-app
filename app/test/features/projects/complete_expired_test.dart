import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#66): "Complete expired" in a list's menu.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shop')];
    data.tasks.all = [
      sampleTask(id: 1, title: 'Old offer', end: DateTime(2026, 10, 9)),
      sampleTask(id: 2, title: 'Old sub', end: DateTime(2026, 10)),
      sampleTask(id: 3, title: 'Future', end: DateTime(2026, 10, 11)),
      sampleTask(id: 4, title: 'No end'),
      sampleTask(id: 7, title: 'Today 0:00', end: DateTime(2026, 10, 10)),
      sampleTask(
        id: 8,
        title: 'Today 23:59',
        end: DateTime(2026, 10, 10, 23, 59),
      ),
      sampleTask(
        id: 9,
        title: 'Yesterday 23:59',
        end: DateTime(2026, 10, 9, 23, 59),
      ),
      sampleTask(id: 5, title: 'Done old', done: true, end: DateTime(2026, 10)),
      sampleTask(
        id: 6,
        title: 'Other list',
        projectId: 2,
        end: DateTime(2026, 10),
      ),
    ];
  });

  Future<void> pumpProject(WidgetTester tester, {bool enabled = true}) async {
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      completeExpired: enabled,
    );
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(1));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester) async {
    await tester.tap(find.byTooltip(en.moreActions));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectCompleteExpired));
    await tester.pumpAndSettle();
  }

  testWidgets('completes only the open tasks that ended, Undo reopens', (
    tester,
  ) async {
    await pumpProject(tester);
    await choose(tester);
    expect(find.text(en.projectCompleteExpiredAsk(3)), findsOneWidget);

    await tester.tap(find.text(en.projectCompleteExpiredConfirm));
    await tester.pumpAndSettle();

    expect(
      data.tasks.writes,
      unorderedEquals(['setDone 1 true', 'setDone 2 true', 'setDone 9 true']),
    );
    expect(find.text(en.projectCompleteExpiredDone(3)), findsOneWidget);

    await tester.tap(find.text(en.undo));
    await tester.pumpAndSettle();
    expect(
      data.tasks.writes.skip(3),
      unorderedEquals(['undoDone 1', 'undoDone 2', 'undoDone 9']),
    );
  });

  testWidgets('Cancel changes nothing', (tester) async {
    await pumpProject(tester);
    await choose(tester);
    await tester.tap(find.text(en.cancel));
    await tester.pumpAndSettle();

    expect(data.tasks.writes, isEmpty);
    expect(find.text(en.projectCompleteExpiredDone(3)), findsNothing);
  });

  testWidgets('nothing expired says so and asks nothing', (tester) async {
    data.tasks.all = [
      sampleTask(id: 3, title: 'Future', end: DateTime(2026, 11)),
    ];
    await pumpProject(tester);
    await choose(tester);

    expect(find.text(en.projectCompleteExpiredNone), findsOneWidget);
    expect(data.tasks.writes, isEmpty);
  });

  testWidgets('switched off, the menu has no such item', (tester) async {
    await pumpProject(tester, enabled: false);
    await tester.tap(find.byTooltip(en.moreActions));
    await tester.pumpAndSettle();
    expect(find.text(en.projectCompleteExpired), findsNothing);
  });
}
