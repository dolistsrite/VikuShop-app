import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';
import '../quick_add/presentation/composer_harness.dart';

/// This fork (#150): a priority is chevrons everywhere, not a flag.
void main() {
  Finder chevrons() => find.byType(PriorityChevrons);
  Finder pseudo() => find.byWidgetPredicate(
    (widget) =>
        widget is Icon && widget.icon?.fontFamily == 'PriorityFieldIcon',
    skipOffstage: false,
  );

  group('new task form', () {
    late ComposerHarness harness;

    setUp(() {
      harness = ComposerHarness();
      harness.data.tasks.all = [sampleTask(id: 1, title: 'Existing')];
    });

    Finder field() => find.byKey(const ValueKey('compact-priority'));

    testWidgets('the field has the neutral chevrons, a set priority its '
        'level and name; the preview chip its chevrons', (tester) async {
      await harness.open(tester, compact: true, priorityChevrons: true);
      expect(
        find.descendant(
          of: field(),
          matching: find.byIcon(Icons.flag_outlined),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: field(), matching: find.byType(FieldIcon)),
        findsOneWidget,
      );
      expect(find.descendant(of: field(), matching: chevrons()), findsNothing);

      expect(pseudo(), findsNothing);
      await typeLine(tester, 'Milk !4');
      expect(
        find.descendant(of: field(), matching: chevrons()),
        findsOneWidget,
      );
      expect(
        find.descendant(of: field(), matching: find.text(en.priorityUrgent)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NewTaskSheet),
          matching: find.byIcon(Icons.flag_outlined),
        ),
        findsNothing,
      );
    });

    testWidgets('the priority choice shows every level with chevrons', (
      tester,
    ) async {
      await harness.open(tester, compact: true, priorityChevrons: true);
      await tester.tap(field());
      await tester.pumpAndSettle();
      expect(chevrons(), findsNWidgets(6));
      expect(find.byIcon(Icons.flag_outlined), findsNothing);
      expect(find.text(en.priorityHigh), findsOneWidget);
    });

    testWidgets('the form keeps the flag with the switch off', (tester) async {
      await harness.open(tester, compact: true);
      expect(
        find.descendant(
          of: field(),
          matching: find.byIcon(Icons.flag_outlined),
        ),
        findsOneWidget,
      );
      await tester.tap(field());
      await tester.pumpAndSettle();
      expect(chevrons(), findsNothing);
    });
  });

  group('task page', () {
    final now = DateTime(2026, 10, 10, 12);
    late SyncFakes data;

    setUp(() {
      data = SyncFakes(now: now);
      data.projects.all = [sampleProject(id: 1, title: 'Work')];
      data.tasks.all = [
        sampleTask(
          id: 1,
          title: 'Pay the rent',
        ).copyWith(priority: TaskPriority.high),
      ];
    });

    testWidgets('the row has the neutral chevrons, its value the level '
        'chevrons and the name; the choice every level', (tester) async {
      usePhoneSurface(tester, logicalSize: const Size(400, 1800));
      await pumpSignedInApp(
        tester,
        sync: data,
        now: now,
        priorityChevrons: true,
      );
      final context = containerOf(tester)
          .read(appRouterProvider)
          .routerDelegate
          .navigatorKey
          .currentContext!;
      unawaited(showTaskDetail(context, task: data.tasks.find(1)!));
      await tester.pumpAndSettle();

      final sheet = find.byType(TaskDetailSheet);
      Finder inSheet(Finder f) => find.descendant(of: sheet, matching: f);
      expect(pseudo(), findsNothing);
      expect(inSheet(find.byIcon(Icons.flag_outlined)), findsNothing);
      expect(inSheet(find.byType(FieldIcon)), findsWidgets);
      expect(inSheet(chevrons()), findsOneWidget);
      expect(inSheet(find.text(en.priorityHigh)), findsOneWidget);

      await tester.tap(inSheet(find.text(en.priorityHigh)));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Dialog), matching: chevrons()),
        findsNWidgets(6),
      );
    });
  });
}
