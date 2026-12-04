import 'package:vikunja_domain/vikunja_domain.dart';

const _breakpointHours = [9, 12, 15, 18, 21];

/// The web's `calculateNearestHours`: the next of 9, 12, 15, 18 and 21, a
/// full hour counting as its own breakpoint; after 21:00 it is 9, which
/// [atDefaultTime] moves to 23:59 on today (QA-8).
int nearestBreakpointHour(DateTime now) {
  for (final hour in _breakpointHours) {
    if (now.hour < hour || (now.hour == hour && now.minute == 0)) return hour;
  }
  return _breakpointHours.first;
}

/// The date of [day] at the web's `getDateWithTime`: the user's
/// `default_due_time` ([defaultTime]), else the breakpoint for [now]; on
/// today never a time that has passed ([notPassedToday]).
DateTime atDefaultTime(
  DateTime day, {
  required DateTime now,
  ClockTime? defaultTime,
}) => notPassedToday(
  withDefaultTime(day, now: now, defaultTime: defaultTime),
  now: now,
);

/// [day] at the user's `default_due_time` ([defaultTime]), else at the
/// breakpoint for [now], as the web's `getDateWithTime`, also when that
/// has passed: where the user picks the time next, as in the time picker.
DateTime withDefaultTime(
  DateTime day, {
  required DateTime now,
  ClockTime? defaultTime,
}) => switch (defaultTime) {
  ClockTime(:final hour, :final minute) => DateTime(
    day.year,
    day.month,
    day.day,
    hour,
    minute,
  ),
  null => DateTime(day.year, day.month, day.day, nearestBreakpointHour(now)),
};

/// [date], or 23:59 of today when [date] is a minute of today that has
/// passed: a date the user gave without a time is never overdue the
/// moment it is set (QA-8; the web keeps the passed time). The minute of
/// [now] itself has not passed, so 12:00 at 12:00:30 stays, as the
/// breakpoints count a full hour as their own.
DateTime notPassedToday(DateTime date, {required DateTime now}) =>
    date.isBefore(
          DateTime(now.year, now.month, now.day, now.hour, now.minute),
        ) &&
        date.year == now.year &&
        date.month == now.month &&
        date.day == now.day
    ? DateTime(now.year, now.month, now.day, 23, 59)
    : date;

/// Which date of a task a day is for.
enum TaskDateKind { start, end, due }

/// This fork (#104): [day] at the boundary of the day for dates asked for
/// without a time: 00:00 for a start, 23:59 for an end or due date, in the
/// local time of [day]. A date of a day is never overdue before the day ends.
DateTime dayBoundary(DateTime day, TaskDateKind kind) => switch (kind) {
  TaskDateKind.start => DateTime(day.year, day.month, day.day),
  TaskDateKind.end ||
  TaskDateKind.due => DateTime(day.year, day.month, day.day, 23, 59),
};

/// This fork (#104): whether an open [task] is overdue by the calendar day,
/// where task dates have no time: its due day, in local time, lies before
/// today's. A task due at any time today is not overdue, so a date set
/// without a time (or an older one with a time) stays due until the day ends.
/// `Task.isOverdue` keeps the minute-exact rule for where dates carry a time.
bool isOverdueByDay(Task task, DateTime now) {
  final due = task.dueDate?.toLocal();
  if (task.done || due == null) return false;
  final today = now.toLocal();
  return DateTime(
    due.year,
    due.month,
    due.day,
  ).isBefore(DateTime(today.year, today.month, today.day));
}
