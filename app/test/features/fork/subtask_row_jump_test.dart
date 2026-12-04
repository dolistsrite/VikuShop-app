import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#20): a subtask's row in the task page has its final height
/// in the first frame it is shown; its labels come with the task (the
/// database's `relatedLabels`, tested in tasks_dao_test.dart), not a frame
/// later. Here the task's subtask is, or is not, given its labels.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  void seed({required bool labelsInTask}) {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Shop')];
    final milk = sampleTask(id: 1, title: 'Milk');
    final offer = sampleTask(
      id: 2,
      title: '1,49 € · 180 g',
      labels: [sampleLabel(id: 1, title: 'Aldi', hexColor: 'ffcc00')],
    );
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Milk',
        relatedTasks: {
          // Without the switch the relation brings a bare task.
          TaskRelationKind.subtask: [
            if (labelsInTask) offer else offer.copyWith(labels: const []),
          ],
        },
      ),
      offer.copyWith(
        relatedTasks: {
          TaskRelationKind.parentTask: [milk],
        },
      ),
    ];
  }

  /// The heights the offer's row has in every frame from the tap on.
  Future<List<double>> heightsWhileOpening(
    WidgetTester tester, {
    required bool labelsInTask,
  }) async {
    seed(labelsInTask: labelsInTask);
    usePhoneSurface(tester, logicalSize: const Size(360, 1200));
    await pumpSignedInApp(tester, sync: data, now: now, simpleDetailPage: true);
    await tester.tap(find.text('Milk'));
    final heights = <double>[];
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump();
      final row = find.byType(RelationRow);
      if (row.evaluate().isNotEmpty) heights.add(tester.getSize(row).height);
    }
    return heights;
  }

  testWidgets('with the labels in the task the row never changes height', (
    tester,
  ) async {
    final heights = await heightsWhileOpening(tester, labelsInTask: true);

    expect(heights, isNotEmpty);
    expect(heights.toSet(), hasLength(1), reason: '$heights');
    expect(heights.first, greaterThan(56));
  });

  testWidgets('without them in the task the row grows when the labels '
      'arrive', (tester) async {
    final heights = await heightsWhileOpening(tester, labelsInTask: false);

    expect(heights.toSet().length, greaterThan(1), reason: '$heights');
  });
}
