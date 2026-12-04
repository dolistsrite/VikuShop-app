import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/core/settings/new_task_form_always.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

// This fork (#111): the description and the labels are always in the form.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
  });

  Future<void> openForm(
    WidgetTester tester, {
    required bool always,
    bool hidden = true,
    Size size = const Size(360, 800),
  }) async {
    usePhoneSurface(tester, logicalSize: size);
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      newTaskFormAlways: always,
      remindersHidden: hidden,
      repeatsHidden: hidden,
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
  }

  testWidgets('show the description and labels at once, with no switch', (
    tester,
  ) async {
    await openForm(tester, always: true);

    expect(find.byType(NewTaskSheet), findsOneWidget);
    expect(find.text(en.taskDetailDescription), findsOneWidget);
    expect(find.text(en.taskDetailLabels), findsWidgets);
    expect(find.text(en.newTaskMoreOptions), findsNothing);
    expect(find.text(en.newTaskFewerOptions), findsNothing);
    expect(find.text(en.newTaskAdd), findsOneWidget);
  });

  testWidgets('keep the switch while reminders or repeats are shown', (
    tester,
  ) async {
    await openForm(tester, always: true, hidden: false);

    expect(find.text(en.taskDetailDescription), findsOneWidget);
    expect(find.text(en.taskDetailReminders), findsNothing);
    expect(find.text(en.newTaskMoreOptions), findsOneWidget);

    await tester.tap(find.text(en.newTaskMoreOptions));
    await tester.pumpAndSettle();

    expect(find.text(en.taskDetailReminders), findsOneWidget);
    expect(find.text(en.taskEditRepeat), findsOneWidget);
  });

  testWidgets(
    'keep Add in view and the labels reachable with the keyboard up',
    (tester) async {
      // 1080x2400 px at a ratio of 3: 360x800 dp, a keyboard of 300 dp.
      await openForm(tester, always: true);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final add = tester.getRect(
        find.widgetWithText(FilledButton, en.newTaskAdd),
      );
      expect(add.bottom, lessThanOrEqualTo(800 - 300 + 0.5));

      await tester.scrollUntilVisible(
        find.text(en.taskDetailLabels).last,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(en.taskDetailLabels), findsWidgets);
    },
  );

  testWidgets(
    'keep the focused field in view on 360x640 with a 280 dp keyboard',
    (tester) async {
      await openForm(tester, always: true, size: const Size(360, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280 * 3);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      const visibleBottom = 640 - 280 + 0.5;

      bool inView(Finder field) {
        final rect = tester.getRect(field);
        return rect.top >= 0 && rect.bottom <= visibleBottom;
      }

      final title = find.byType(TextField).first;
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(inView(title), isTrue);

      final description = find.widgetWithText(
        TextField,
        en.taskDetailDescription,
      );
      await tester.ensureVisible(description);
      await tester.pumpAndSettle();
      await tester.tap(description);
      await tester.pumpAndSettle();
      await tester.enterText(
        description,
        List.generate(12, (i) => 'Line $i').join('\n'),
      );
      await tester.pumpAndSettle();
      expect(inView(description), isTrue);

      expect(
        tester.getRect(find.widgetWithText(FilledButton, en.newTaskAdd)).bottom,
        lessThanOrEqualTo(visibleBottom),
      );

      await tester.scrollUntilVisible(
        find.text(en.taskDetailLabels).last,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(inView(find.text(en.taskDetailLabels).last), isTrue);
    },
  );

  testWidgets('hide them behind the switch with it off', (tester) async {
    await openForm(tester, always: false);

    expect(find.text(en.taskDetailDescription), findsNothing);
    expect(find.text(en.newTaskMoreOptions), findsOneWidget);
  });

  test('the switch is on in the app', () {
    expect(ProviderContainer().read(newTaskFormAlwaysProvider), isTrue);
  });
}
