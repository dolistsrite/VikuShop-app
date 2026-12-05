import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/app/theme/app_theme.dart';
import 'package:vikunja_mobile/features/projects/presentation/table_columns_sheet.dart';
import 'package:vikunja_mobile/features/quick_add/presentation/quick_add_help_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_selection.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/server_connections.dart';
import '../../helpers/sync_fakes.dart';
import '../quick_add/presentation/composer_harness.dart';

/// This fork (#150): every site of the priority's field icon draws chevrons
/// with the switch on, the flag with it off, and never the pseudo icon.
void main() {
  Finder pseudo() => find.byWidgetPredicate(
    (widget) =>
        widget is Icon && widget.icon?.fontFamily == 'PriorityFieldIcon',
    skipOffstage: false,
  );
  Finder flag() => find.byIcon(Icons.flag_outlined);
  Finder neutral() => find.byWidgetPredicate(
    (widget) => widget is FieldIcon && widget.icon == priorityFieldIcon,
    skipOffstage: false,
  );

  Future<void> pumpPlain(
    WidgetTester tester,
    Widget child, {
    required bool chevrons,
    bool scope = true,
  }) async {
    final app = MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(body: child),
    );
    await tester.pumpWidget(
      scope
          ? ProviderScope(
              overrides: appOverrides(priorityChevrons: chevrons),
              child: app,
            )
          : app,
    );
  }

  for (final chevrons in [true, false]) {
    final mode = chevrons ? 'on' : 'off';

    testWidgets('the selection bar, switch $mode', (tester) async {
      await pumpPlain(
        tester,
        Align(
          alignment: Alignment.bottomCenter,
          child: TaskSelectionActionBar(
            selected: [sampleTask(id: 1, title: 'A')],
            onAction: (_) {},
          ),
        ),
        chevrons: chevrons,
      );
      expect(pseudo(), findsNothing);
      expect(neutral(), findsOneWidget);
      expect(flag(), chevrons ? findsNothing : findsOneWidget);
    });

    testWidgets('the table columns sheet, switch $mode', (tester) async {
      await pumpPlain(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(
              showTableColumnsSheet(
                context,
                columns: {TableColumn.title, TableColumn.priority},
                onChanged: (_) {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
        chevrons: chevrons,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(pseudo(), findsNothing);
      expect(flag(), chevrons ? findsNothing : findsOneWidget);
    });

    testWidgets('the minimum priority setting, switch $mode', (tester) async {
      usePhoneSurface(tester);
      final auth = AuthFakes();
      final data = SyncFakes();
      await auth.seedAccount(
        fullServer270(),
        tokens: issueTokens(issuedAt: DateTime.now().toUtc()),
      );
      await pumpVikunjaApp(
        tester,
        auth: auth,
        sync: data,
        priorityChevrons: chevrons,
      );
      unawaited(
        containerOf(tester)
            .read(appRouterProvider)
            .push(AppRoutes.accountSettings),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(en.accountSettingsMinimumPriority),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(pseudo(), findsNothing);
      expect(flag(), chevrons ? findsNothing : findsOneWidget);
    });

    testWidgets('the quick add help, switch $mode', (tester) async {
      final harness = ComposerHarness();
      await harness.open(tester, priorityChevrons: chevrons);
      await tester.tap(find.byTooltip(en.quickAddHelp));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(en.quickAddHelpPriorityTitle),
        200,
        scrollable: find
            .descendant(
              of: find.byType(QuickAddHelpSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(pseudo(), findsNothing);
      expect(flag(), chevrons ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('without a provider scope the icon is the flag and nothing '
      'throws', (tester) async {
    await pumpPlain(
      tester,
      Column(
        children: [
          const FieldIcon(priorityFieldIcon),
          Builder(
            builder: (context) =>
                priorityOptionLeading(context, TaskPriority.high) ??
                const Text('none'),
          ),
        ],
      ),
      chevrons: true,
      scope: false,
    );
    expect(flag(), findsOneWidget);
    expect(find.text('none'), findsOneWidget);
    expect(pseudo(), findsNothing);
  });

  testWidgets('the neutral icon is an up over a down chevron, not the high '
      'level shape', (tester) async {
    await pumpPlain(tester, const FieldIcon(priorityFieldIcon), chevrons: true);
    final painters = [
      for (final paint in tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(FieldIcon),
          matching: find.byType(CustomPaint),
        ),
      ))
        paint.painter,
    ];
    expect(painters.whereType<PriorityFieldGlyphPainter>(), hasLength(1));
    // The level chevrons (what a value draws) are another painter.
    expect(painters.length, 1);
    expect(find.byType(PriorityChevrons), findsNothing);
  });

  testWidgets('the table meta item draws no pseudo icon', (tester) async {
    await pumpPlain(
      tester,
      const TableDateItem(column: TableColumn.dueDate, text: 'x'),
      chevrons: true,
    );
    expect(pseudo(), findsNothing);
  });
}
