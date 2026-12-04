import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/l10n/picker_localizations.dart';
import 'package:vikunja_mobile/app/theme/app_theme.dart';
import 'package:vikunja_mobile/core/settings/date_only_settings.dart';
import 'package:vikunja_mobile/core/time/clock_provider.dart';
import 'package:vikunja_mobile/features/tasks/application/date_shortcuts.dart';
import 'package:vikunja_mobile/features/tasks/application/display_settings.dart';
import 'package:vikunja_mobile/features/tasks/presentation/edit/date_field.dart';
import 'package:vikunja_mobile/features/tasks/presentation/moment_formatter.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/date_time_picker.dart';
import 'package:vikunja_mobile/l10n/generated/app_localizations_de.dart';
import 'package:vikunja_mobile/l10n/generated/app_localizations_en.dart';

/// This fork (#104): task dates without a time.
void main() {
  // A Monday morning.
  final now = DateTime(2026, 10, 19, 10, 15);
  const twentyFour = DisplaySettings(timeFormat: TimeFormat.twentyFourHour);

  group('dayWithTime', () {
    test('gives the day boundary of the kind of date', () {
      for (final (kind, expected) in [
        (TaskDateKind.start, DateTime(2026, 10, 24)),
        (TaskDateKind.end, DateTime(2026, 10, 24, 23, 59)),
        (TaskDateKind.due, DateTime(2026, 10, 24, 23, 59)),
      ]) {
        expect(
          dayWithTime(
            DateTime(2026, 10, 24),
            // A time already set does not carry over.
            current: DateTime(2026, 10, 21, 9, 30),
            now: now,
            defaultTime: const ClockTime(17, 45),
            dateOnlyOf: kind,
          ),
          expected,
          reason: '$kind',
        );
      }
    });

    test('keeps the time of the date with the switch off', () {
      expect(
        dayWithTime(
          DateTime(2026, 10, 24),
          current: DateTime(2026, 10, 21, 9, 30),
          now: now,
          defaultTime: null,
        ),
        DateTime(2026, 10, 24, 9, 30),
      );
    });
  });

  group('MomentFormatter without times', () {
    late MaterialLocalizations materialEn;
    late MaterialLocalizations materialDe;

    setUpAll(() async {
      materialEn = await appMaterialLocalizationsDelegate.load(
        const Locale('en'),
      );
      materialDe = await appMaterialLocalizationsDelegate.load(
        const Locale('de'),
      );
    });

    MomentFormatter formatter({
      bool dateOnly = true,
      bool german = false,
      DateDisplay? display,
    }) => MomentFormatter(
      l10n: german ? AppLocalizationsDe() : AppLocalizationsEn(),
      material: german ? materialDe : materialEn,
      settings: DisplaySettings(dateDisplay: display),
      alwaysUse24HourFormat: true,
      dateOnly: dateOnly,
    );

    final due = DateTime(2026, 10, 24, 23, 59);

    test('shows the day without a time', () {
      final text = formatter().taskAbsolute(due);

      expect(text, materialEn.formatShortDate(due));
      expect(text, isNot(contains('23')));
      expect(text, isNot(contains(':')));
    });

    test('keeps the time with the switch off', () {
      expect(formatter(dateOnly: false).taskAbsolute(due), contains('23:59'));
    });

    test('the date the user picked on the web comes without its time', () {
      expect(
        formatter(display: DateDisplay.dayMonthYearDashed).taskAbsolute(due),
        '24-10-2026',
      );
      expect(
        formatter(
          display: DateDisplay.dayMonthYear,
          german: true,
        ).taskAbsolute(due),
        '24. Oktober 2026',
      );
      expect(
        formatter(display: DateDisplay.weekdayDayMonthYear)
            .taskSemanticsLabel(due),
        'Saturday, October 24, 2026',
      );
    });

    test('relative by the calendar day, however late in it', () {
      String relative(DateTime moment, {bool german = false}) =>
          formatter(german: german).taskRelative(moment, now: now);

      expect(relative(DateTime(2026, 10, 19, 23, 59)), 'today');
      expect(relative(DateTime(2026, 10, 19)), 'today');
      expect(relative(DateTime(2026, 10, 20, 23, 59)), 'tomorrow');
      expect(relative(DateTime(2026, 10, 22, 23, 59)), 'in 3 days');
      expect(relative(DateTime(2026, 10, 18, 23, 59)), 'yesterday');
      expect(relative(DateTime(2026, 10, 17, 23, 59)), '2 days ago');
      expect(relative(DateTime(2026, 10, 19, 23, 59), german: true), 'heute');
      expect(
        relative(DateTime(2026, 10, 22, 23, 59), german: true),
        'in 3 Tagen',
      );
    });

    test('relative as before with the switch off', () {
      expect(
        formatter(dateOnly: false)
            .taskRelative(DateTime(2026, 10, 19, 23, 59), now: now),
        'in 14 hours',
      );
    });
  });

  group('pickDateTime without a time', () {
    Future<List<DateTime?>> open(
      WidgetTester tester, {
      TaskDateKind? kind,
      DateTime? current,
    }) async {
      final picked = <DateTime?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => picked.add(
                  await pickDateTime(
                    context,
                    current: current,
                    now: now,
                    display: twentyFour,
                    dateOnlyOf: kind,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return picked;
    }

    Future<void> confirmDay(WidgetTester tester, String day) async {
      await tester.tap(find.text(day));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    testWidgets('a due date asks for the day only and ends it at 23:59', (
      tester,
    ) async {
      final picked = await open(tester, kind: TaskDateKind.due);

      await confirmDay(tester, '24');

      expect(find.byType(TimePickerDialog), findsNothing);
      expect(picked, [DateTime(2026, 10, 24, 23, 59)]);
    });

    testWidgets('a start begins its day at 00:00', (tester) async {
      final picked = await open(
        tester,
        kind: TaskDateKind.start,
        current: DateTime(2026, 10, 21, 9, 30),
      );

      await confirmDay(tester, '24');

      expect(find.byType(TimePickerDialog), findsNothing);
      expect(picked, [DateTime(2026, 10, 24)]);
    });

    testWidgets('without a kind, as for a reminder, the time is asked for', (
      tester,
    ) async {
      await open(tester);

      await confirmDay(tester, '24');

      expect(find.byType(TimePickerDialog), findsOneWidget);
    });
  });

  // This fork (#104): the iOS date wheel.
  group('pickDateTime on iOS', () {
    testWidgets('a date asks for the day on the wheel and ends it at 23:59', (
      tester,
    ) async {
      final picked = <DateTime?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light().copyWith(platform: TargetPlatform.iOS),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => picked.add(
                  await pickDateTime(
                    context,
                    current: null,
                    now: now,
                    display: twentyFour,
                    dateOnlyOf: TaskDateKind.due,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      expect(
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .mode,
        CupertinoDatePickerMode.date,
      );
      await tester.tap(find.text(AppLocalizationsEn().pickerDone));
      await tester.pumpAndSettle();

      expect(picked, [DateTime(2026, 10, 19, 23, 59)]);
    });
  });

  group('DateField', () {
    Future<void> pumpField(
      WidgetTester tester, {
      required bool dateOnly,
      required DateTime value,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dateOnlyInEffectProvider.overrideWithValue(dateOnly),
            clockProvider.overrideWithValue(() => now),
            displaySettingsProvider.overrideWithValue(twentyFour),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(
              body: DateField(
                label: 'Due date',
                clearLabel: 'Clear due date',
                icon: Icons.calendar_today_outlined,
                kind: TaskDateKind.due,
                value: value,
                shortcuts: buildDateShortcuts(now),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets("the chosen shortcut says 'Today' without a time", (
      tester,
    ) async {
      await pumpField(
        tester,
        dateOnly: true,
        value: DateTime(2026, 10, 19, 23, 59),
      );

      expect(find.text('Today'), findsOneWidget);
      expect(find.textContaining('23:59'), findsNothing);
    });

    testWidgets('with the switch off it names the time as before', (
      tester,
    ) async {
      await pumpField(
        tester,
        dateOnly: false,
        value: DateTime(2026, 10, 19, 18),
      );

      expect(find.textContaining('18:00'), findsOneWidget);
    });
  });
}
