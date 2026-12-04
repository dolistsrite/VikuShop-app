import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/core/settings/date_only_settings.dart';
import 'package:vikunja_mobile/core/time/moments.dart';
import 'package:vikunja_mobile/features/tasks/application/display_settings.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relative_time.dart';

/// Instants as the user set dates and times up on the web (`date_display`,
/// `time_format`), in device local time; what they never set keeps the
/// app's own formats: relative where the app says how far away a moment
/// is, the device's short date and 12/24-hour clock where it shows the
/// moment itself.
final class MomentFormatter {
  new({
    required this.l10n,
    required this.material,
    required this.settings,
    required this.alwaysUse24HourFormat,
    this.dateOnly = false,
  });

  factory of(
    BuildContext context,
    DisplaySettings settings, {
    bool? dateOnly,
  }) => MomentFormatter(
    l10n: context.l10n,
    material: MaterialLocalizations.of(context),
    settings: settings,
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    dateOnly: dateOnly ?? dateOnlyIn(context),
  );

  factory watch(BuildContext context, WidgetRef ref) => MomentFormatter.of(
    context,
    ref.watch(displaySettingsProvider),
    dateOnly: ref.watch(dateOnlyInEffectProvider),
  );

  final AppLocalizations l10n;
  final MaterialLocalizations material;
  final DisplaySettings settings;

  /// This fork (#104): whether the task dates (start, end, due) are shown
  /// without a time, through the `task...` methods below. Reminders, comments
  /// and the like keep [relative] and [absolute].
  final bool dateOnly;

  /// The device's 24-hour switch, which holds the region's default.
  final bool alwaysUse24HourFormat;

  bool get uses24HourFormat =>
      settings.use24HourFormat ??
      hourFormat(
            of: material.timeOfDayFormat(
              alwaysUse24HourFormat: alwaysUse24HourFormat,
            ),
          ) !=
          HourFormat.h;

  /// Where the app says how far away [moment] is: task rows, the metadata
  /// line, comments and the inbox.
  String relative(DateTime moment, {required DateTime now}) {
    if (chosenAbsolute(moment) case final text?) return text;
    if (settings.dateDisplay == DateDisplay.relative &&
        moment.difference(now).abs() < const Duration(minutes: 1)) {
      return l10n.relativeJustNow;
    }
    return formatRelativeTime(l10n, moment, now: now);
  }

  /// Where the app shows [moment] itself: the detail sheet's dates and
  /// reminders, the edit page and the new-task sheet.
  String absolute(DateTime moment) =>
      chosenAbsolute(moment) ??
      l10n.momentShortDateTime(
        material.formatShortDate(moment.toLocal()),
        timeOfDay(moment),
      );

  /// For screen readers once the user picked a date display: the long date
  /// with the weekday, as the web's tooltips show every date. Null before,
  /// where each place keeps what it read out so far.
  String? semanticsLabel(DateTime moment) => settings.dateDisplay == null
      ? null
      : _written(moment, intl.DateFormat.yMMMMEEEEd(l10n.localeName));

  /// [absolute] as screen readers hear it.
  String spokenAbsolute(DateTime moment) =>
      semanticsLabel(moment) ?? absolute(moment);

  /// This fork (#104): where the app says how far away a task date is:
  /// [relative] while the dates carry a time, else by the calendar day.
  String taskRelative(DateTime moment, {required DateTime now}) =>
      dateOnly ? dayRelative(moment, now: now) : relative(moment, now: now);

  /// This fork (#104): a task date itself, with its time unless [dateOnly].
  String taskAbsolute(DateTime moment) =>
      dateOnly ? dateOfDay(moment) : absolute(moment);

  /// This fork (#104): [semanticsLabel] of a task date, without the time
  /// under [dateOnly].
  String? taskSemanticsLabel(DateTime moment) => !dateOnly
      ? semanticsLabel(moment)
      : settings.dateDisplay == null
      ? null
      : intl.DateFormat.yMMMMEEEEd(l10n.localeName).format(moment.toLocal());

  /// This fork (#104): [spokenAbsolute] of a task date.
  String taskSpokenAbsolute(DateTime moment) =>
      taskSemanticsLabel(moment) ?? taskAbsolute(moment);

  /// This fork (#104): how far away the calendar day of [moment] is, however
  /// late in it: today, tomorrow, in 3 days, yesterday, 2 days ago. The
  /// absolute format the user picked on the web stays, without its time.
  String dayRelative(DateTime moment, {required DateTime now}) {
    if (chosenAbsolute(moment, withTime: false) case final text?) return text;
    final local = moment.toLocal();
    final today = now.toLocal();
    if (calendarDaysBetween(today, local) == 0) return l10n.relativeToday;
    // Both at noon, so that the rounding of formatRelativeTime counts whole
    // days, whatever the hours of the two.
    return formatRelativeTime(
      l10n,
      DateTime(local.year, local.month, local.day, 12),
      now: DateTime(today.year, today.month, today.day, 12),
    );
  }

  /// This fork (#104): the calendar day of [moment] in the date format the
  /// user picked on the web, else the device's short date.
  String dateOfDay(DateTime moment) =>
      chosenAbsolute(moment, withTime: false) ??
      material.formatShortDate(moment.toLocal());

  String timeOfDay(DateTime moment) {
    final local = moment.toLocal();
    if (settings.timeFormat == null) {
      return material.formatTimeOfDay(
        TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: alwaysUse24HourFormat,
      );
    }
    return _time(local, padded: false);
  }

  /// [moment] in the absolute format the user picked on the web; null
  /// while they have none.
  ///
  /// This fork (#104): [withTime] false leaves the time out.
  String? chosenAbsolute(DateTime moment, {bool withTime = true}) {
    final locale = l10n.localeName;
    final local = moment.toLocal();
    String numeric(String date) =>
        intl.DateFormat(date, locale).format(local) +
        (withTime ? ' ${_time(local, padded: true)}' : '');
    return switch (settings.dateDisplay) {
      null || DateDisplay.relative => null,
      DateDisplay.monthDayYearDashed => numeric('MM-dd-yyyy'),
      DateDisplay.dayMonthYearDashed => numeric('dd-MM-yyyy'),
      DateDisplay.yearMonthDayDashed => numeric('yyyy-MM-dd'),
      DateDisplay.monthDayYearSlashed => numeric('MM/dd/yyyy'),
      DateDisplay.dayMonthYearSlashed => numeric('dd/MM/yyyy'),
      DateDisplay.yearMonthDaySlashed => numeric('yyyy/MM/dd'),
      DateDisplay.dayMonthYear => _written(
        moment,
        intl.DateFormat.yMMMMd(locale),
        withTime: withTime,
      ),
      DateDisplay.weekdayDayMonthYear => _written(
        moment,
        intl.DateFormat.yMMMMEEEEd(locale),
        withTime: withTime,
      ),
    };
  }

  String _written(
    DateTime moment,
    intl.DateFormat date, {
    bool withTime = true,
  }) {
    final local = moment.toLocal();
    if (!withTime) return date.format(local);
    return l10n.momentDateAtTime(
      date.format(local),
      _time(local, padded: false),
    );
  }

  /// The web's clocks: `HH:mm`, and in 12 hours `hh:mm A` after a numeric
  /// date but `h:mm a` after a written one; AM/PM in German too, and in
  /// regions whose own is am/pm, such as en_GB.
  String _time(DateTime local, {required bool padded}) {
    final pattern = uses24HourFormat
        ? 'HH:mm'
        : padded
        ? 'hh:mm a'
        : 'h:mm a';
    return intl.DateFormat(
      pattern,
      intl.Intl.shortLocale(l10n.localeName),
    ).format(local);
  }
}
