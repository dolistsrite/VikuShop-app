import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/settings/repeats_hidden.dart';
import 'package:vikunja_mobile/features/quick_add/application/quick_add_grammar.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

// This fork (#108): the app offers no repeats.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Report',
        due: DateTime(2026, 10, 12, 9, 30),
        repeatAfter: const Duration(days: 7),
      ),
    ];
  });

  Future<void> openDetail(WidgetTester tester, {required bool hidden}) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2200));
    await pumpSignedInApp(tester, sync: data, now: now, repeatsHidden: hidden);
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();
  }

  group('details', () {
    testWidgets('show no repeat row with the switch on', (tester) async {
      await openDetail(tester, hidden: true);

      expect(find.text(en.taskDetailRepeat), findsNothing);
    });

    testWidgets('show the repeat row with the switch off', (tester) async {
      await openDetail(tester, hidden: false);

      expect(find.text(en.taskDetailRepeat), findsOneWidget);
    });
  });

  group('edit page', () {
    Future<void> openEdit(WidgetTester tester, {required bool hidden}) async {
      usePhoneSurface(tester, logicalSize: const Size(360, 2200));
      await pumpSignedInApp(
        tester,
        sync: data,
        now: now,
        repeatsHidden: hidden,
      );
      unawaited(
        containerOf(tester).read(appRouterProvider).push(AppRoutes.taskEdit(1)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('has no repeat fields, and saving leaves the repeat alone', (
      tester,
    ) async {
      await openEdit(tester, hidden: true);

      expect(find.text(en.taskEditRepeat), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, en.taskEditTitleLabel),
        'Report 2',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, en.taskEditSave));
      await tester.pumpAndSettle();

      final changes = data.tasks.updates.single.$2;
      expect(changes.title, 'Report 2');
      // Not named: the repeat stays as the server has it, not emptied.
      expect(changes.repeatAfter, isNull);
      expect(changes.repeatMode, isNull);
    });

    testWidgets('has the repeat fields with the switch off', (tester) async {
      await openEdit(tester, hidden: false);

      expect(find.text(en.taskEditRepeat), findsOneWidget);
    });
  });

  testWidgets('the new task form has no repeat fields with the switch on', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(tester, sync: data, now: now, repeatsHidden: true);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.newTaskMoreOptions));
    await tester.pumpAndSettle();

    expect(find.byType(NewTaskSheet), findsOneWidget);
    expect(find.text(en.taskDetailLabels), findsWidgets);
    expect(find.text(en.taskEditRepeat), findsNothing);
  });

  group('quick add grammar', () {
    final at = DateTime(2026, 10, 10, 12);

    test('reads a repeat phrase upstream', () {
      final parsed = const QuickAddGrammar().parse(
        'Water plants every week',
        now: at,
        mode: QuickAddMagicMode.vikunja,
      );

      expect(parsed.repeats, isNotNull);
      expect(parsed.text, 'Water plants');
    });

    test('leaves the phrase as text without repeats', () {
      final parsed = parseTaskTextWithoutRepeats(
        'Water plants every week',
        now: at,
        mode: QuickAddMagicMode.vikunja,
      );

      expect(parsed.repeats, isNull);
      expect(parsed.repeatPhrase, isNull);
    });
  });

  test('the switch is on in the app', () {
    expect(ProviderContainer().read(repeatsHiddenProvider), isTrue);
  });
}
