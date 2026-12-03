import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/attribute_editors.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: a property row looks the same set or not, its icon (#70)
/// and its height where the text grows.
void main() {
  var robotoLoaded = false;
  setUpAll(() async => robotoLoaded = await loadRoboto());

  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Report',
        priority: TaskPriority.high,
        assignees: const [User(id: 7, username: 'alice', name: 'Alice')],
      ),
      sampleTask(id: 2, title: 'Bare'),
    ];
  });

  Future<void> openDetail(WidgetTester tester, String title) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2400));
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text(title).first);
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder matching) =>
      find.descendant(of: find.byType(TaskDetailSheet), matching: matching);

  Finder rowOf(String name) => find.ancestor(
    of: inSheet(find.text(name)),
    matching: find.byType(InkWell),
  );

  testWidgets('the assignee row has one icon, set or not', (tester) async {
    await openDetail(tester, 'Report');
    expect(
      find.descendant(
        of: rowOf(en.taskDetailRowAssign).first,
        matching: find.byIcon(Icons.person_add_outlined),
      ),
      findsOneWidget,
    );
    expect(inSheet(find.byIcon(Icons.people_outline)), findsNothing);
  });

  testWidgets('the unset assignee row has the same icon', (tester) async {
    await openDetail(tester, 'Bare');
    expect(
      find.descendant(
        of: find.widgetWithText(AddAttributeRow, en.taskDetailRowAssign),
        matching: find.byIcon(Icons.person_add_outlined),
      ),
      findsOneWidget,
    );
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('a set and an unset row are as high at ${scale}x text', (
      tester,
    ) async {
      if (!robotoLoaded) {
        markTestSkipped("the Flutter SDK's Roboto is needed to measure");
        return;
      }
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openDetail(tester, 'Report');

      final set = tester.getSize(rowOf(en.taskDetailPriority).first).height;
      final unset = tester
          .getSize(find.widgetWithText(AddAttributeRow, en.taskDetailRowDue))
          .height;
      expect(unset, set);
      // At the usual size both keep the 48 dp minimum.
      if (scale == 1) expect(unset, kMinInteractiveDimension);
    });
  }

  testWidgets('at 2x text an unset row grows with its text by the padding '
      "of a set row's value", (tester) async {
    if (!robotoLoaded) {
      markTestSkipped("the Flutter SDK's Roboto is needed to measure");
      return;
    }
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openDetail(tester, 'Report');

    final row = find.widgetWithText(AddAttributeRow, en.taskDetailRowDue);
    final text = find.descendant(of: row, matching: find.byType(Text));
    expect(tester.getSize(row).height, tester.getSize(text).height + 2 * 8);
  });
}
