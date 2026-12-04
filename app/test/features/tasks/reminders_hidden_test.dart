import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/settings/reminders_hidden.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

// This fork (#105): the app shows and sets no reminders.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  const dayBefore = TaskReminder(
    relativePeriod: Duration(days: -1),
    relativeTo: ReminderRelativeTo.dueDate,
  );
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Report',

        due: DateTime(2026, 10, 12, 9, 30),
        reminders: const [dayBefore],
      ),
      sampleTask(id: 2, title: 'Bare'),
    ];
  });

  Future<void> openDetail(
    WidgetTester tester,
    String title, {
    required bool hidden,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2200));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      remindersHidden: hidden,
    );
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  group('details', () {
    testWidgets('show no reminder row and no add row with the switch on', (
      tester,
    ) async {
      await openDetail(tester, 'Report', hidden: true);

      expect(find.text(en.taskDetailRowReminder), findsNothing);
      expect(find.text(en.taskDetailEditReminders), findsNothing);
    });

    testWidgets('show no add row for a task without reminders', (tester) async {
      await openDetail(tester, 'Bare', hidden: true);

      expect(find.text(en.taskDetailRowReminder), findsNothing);
      expect(find.text(en.taskDetailSetReminder), findsNothing);
    });

    testWidgets('offer to add one with the switch off', (tester) async {
      await openDetail(tester, 'Bare', hidden: false);

      expect(find.text(en.taskDetailRowReminder), findsOneWidget);
    });

    testWidgets('show the reminder row with the switch off', (tester) async {
      await openDetail(tester, 'Report', hidden: false);

      expect(find.text(en.taskDetailRowReminder), findsOneWidget);
    });
  });

  group('edit page', () {
    Future<void> openEdit(WidgetTester tester, {required bool hidden}) async {
      usePhoneSurface(tester, logicalSize: const Size(360, 2200));
      await pumpSignedInApp(
        tester,
        sync: data,
        now: now,
        remindersHidden: hidden,
      );
      unawaited(
        containerOf(tester).read(appRouterProvider).push(AppRoutes.taskEdit(1)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('has no reminder fields, and saving keeps the reminders', (
      tester,
    ) async {
      await openEdit(tester, hidden: true);

      expect(find.text(en.taskDetailReminders), findsNothing);
      expect(find.text(en.taskEditAddReminder), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, en.taskEditTitleLabel),
        'Report 2',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, en.taskEditSave));
      await tester.pumpAndSettle();

      final changes = data.tasks.updates.single.$2;
      expect(changes.title, 'Report 2');
      // Not named: the reminders stay as the server has them.
      expect(changes.reminders, isNull);
    });

    testWidgets('has the reminder fields with the switch off', (tester) async {
      await openEdit(tester, hidden: false);

      expect(find.text(en.taskDetailReminders), findsOneWidget);
    });
  });

  testWidgets('the new task form has no reminder fields with the switch on', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now, remindersHidden: true);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.newTaskMoreOptions));
    await tester.pumpAndSettle();

    expect(find.byType(NewTaskSheet), findsOneWidget);
    expect(find.text(en.taskDetailLabels), findsWidgets);
    expect(find.text(en.taskDetailReminders), findsNothing);
    expect(find.text(en.taskEditAddReminder), findsNothing);
  });

  test('the switch is on in the app', () {
    expect(ProviderContainer().read(remindersHiddenProvider), isTrue);
  });
}
