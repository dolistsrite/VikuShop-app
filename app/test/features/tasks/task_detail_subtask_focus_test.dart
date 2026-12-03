import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork (#72): the Add subtask field takes the focus, and with it the
/// keyboard, only from a tap or for the next subtask, not when the page
/// opens or is come back to; Back then leaves the page at once.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    final milk = sampleTask(id: 2, title: 'Milk');
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Groceries',
        relatedTasks: {
          TaskRelationKind.subtask: [milk],
        },
      ),
      milk,
    ];
  });

  Finder inSheet(Finder matching) => find.descendant(
    of: find.byType(TaskDetailSheet).first,
    matching: matching,
  );

  Finder field() =>
      inSheet(find.widgetWithText(TextField, en.taskDetailAddSubtask));

  bool focused(WidgetTester tester) =>
      tester.widget<TextField>(field()).focusNode!.hasFocus;

  Future<void> openGroceries(WidgetTester tester) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2000));
    await pumpSignedInApp(tester, sync: data, now: now);
    await tester.tap(find.text('Groceries').first);
    await tester.pumpAndSettle();
  }

  Future<void> addSubtask(WidgetTester tester, String title) async {
    await tester.ensureVisible(field());
    await tester.enterText(field(), title);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('the page opens without the field focused', (tester) async {
    await openGroceries(tester);

    expect(field(), findsOneWidget);
    expect(focused(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('after an add the field keeps the focus for the next', (
    tester,
  ) async {
    await openGroceries(tester);

    await addSubtask(tester, 'Bread');

    expect(data.tasks.creates.single.title, 'Bread');
    expect(focused(tester), isTrue);
  });

  testWidgets('back from a subtask the field is not focused again', (
    tester,
  ) async {
    await openGroceries(tester);
    await addSubtask(tester, 'Bread');
    expect(focused(tester), isTrue);

    await tester.tap(inSheet(find.text('Milk')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailSheet), findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailSheet), findsOneWidget);
    expect(focused(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    // A tap still focuses it.
    await tester.tap(field());
    await tester.pumpAndSettle();
    expect(focused(tester), isTrue);
  });

  testWidgets('with the field focused, one Back leaves the page', (
    tester,
  ) async {
    await openGroceries(tester);
    await tester.tap(field());
    await tester.pumpAndSettle();
    expect(focused(tester), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailSheet), findsNothing);
  });
}
