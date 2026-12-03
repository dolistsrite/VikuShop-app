import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#37): the start and end dates as calendar days, the start
/// with a check, the end with a cross, beside the due date's calendar.
void main() {
  final now = DateTime(2026, 10, 10, 12);

  testWidgets('the start and end rows show calendars with a check and a '
      'cross', (tester) async {
    final data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Quarterly report',
        start: DateTime(2026, 10, 11, 8),
        end: DateTime(2026, 10, 13, 17),
      ),
    ];
    usePhoneSurface(tester, logicalSize: const Size(360, 2200));
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text('Quarterly report'));
    await tester.pumpAndSettle();

    Finder inSheet(Finder matching) =>
        find.descendant(of: find.byType(TaskDetailSheet), matching: matching);
    Finder rowWith(String label, IconData icon) => inSheet(
      find.ancestor(
        of: find.byIcon(icon),
        matching: find.ancestor(
          of: find.text(label),
          matching: find.byType(Row),
        ),
      ),
    );

    expect(
      rowWith(en.taskDetailStartDate, Icons.event_available_outlined),
      findsWidgets,
    );
    expect(
      rowWith(en.taskDetailEndDate, Icons.event_busy_outlined),
      findsWidgets,
    );
    expect(inSheet(find.byIcon(Icons.play_arrow_outlined)), findsNothing);
    expect(inSheet(find.byIcon(Icons.stop_outlined)), findsNothing);
  });
}
