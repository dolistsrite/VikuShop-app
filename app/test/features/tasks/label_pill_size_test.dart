import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#44): a label pill is as high in a list row as in the task
/// page's Labels row and in its subtask rows: one small size everywhere.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  final aldi = sampleLabel(id: 1, title: 'Aldi', hexColor: 'ffcc00');
  final lidl = sampleLabel(id: 2, title: 'Lidl', hexColor: '0050aa');
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shopping')];
    final offer = sampleTask(id: 2, title: '1,49 € · 180 g', labels: [lidl]);
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Butter',
        labels: [aldi],
        relatedTasks: {
          TaskRelationKind.subtask: [offer],
        },
      ),
      offer,
    ];
  });

  /// The drawn pill, without a tap target around it.
  Size pillIn(WidgetTester tester, Finder scope, String title) =>
      tester.getSize(
        find
            .descendant(
              of: find.descendant(
                of: scope,
                matching: find.widgetWithText(LabelPill, title),
              ),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );

  for (final scale in [1.0, 1.5]) {
    testWidgets('list row, Labels row and subtask row: one height at '
        '${scale}x text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      usePhoneSurface(tester, logicalSize: const Size(400, 2400));
      await pumpSignedInApp(tester, sync: data, now: now);

      final inList = pillIn(
        tester,
        find.widgetWithText(TaskRow, 'Butter').first,
        'Aldi',
      );

      await tester.tap(find.text('Butter').first);
      await tester.pumpAndSettle();
      final sheet = find.byType(TaskDetailSheet);
      final inLabelsRow = pillIn(
        tester,
        find
            .ancestor(
              of: find.descendant(
                of: sheet,
                matching: find.text(en.taskDetailLabels),
              ),
              matching: find.byType(InkWell),
            )
            .first,
        'Aldi',
      );
      final inSubtaskRow = pillIn(
        tester,
        find.descendant(of: sheet, matching: find.byType(RelationRow)),
        'Lidl',
      );

      expect(inList.height, inLabelsRow.height);
      expect(inSubtaskRow.height, inLabelsRow.height);
    });
  }

  testWidgets('a pill that opens its tasks keeps a 48 dp tap target', (
    tester,
  ) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2400));
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text('Butter').first);
    await tester.pumpAndSettle();

    final target = find.descendant(
      of: find.widgetWithText(LabelPill, 'Aldi').last,
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
  });
}
