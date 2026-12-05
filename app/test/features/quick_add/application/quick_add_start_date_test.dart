import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/features/quick_add/application/local_quick_add_service.dart';

import '../../../helpers/label_user_fakes.dart';
import '../../../helpers/sample_data.dart';
import '../../../helpers/sync_fakes.dart';
import '../../../helpers/zero_random.dart';

// This fork (#143): a date alone in the quick add is the start date, and
// S, D or E right before it marks start, due or end date.
void main() {
  // Monday, local time.
  final now = DateTime(2026, 10, 12, 10, 15);
  final inbox = sampleProject(id: 4, title: 'Inbox', position: 1);
  late FakeTaskRepository tasks;

  setUp(() {
    tasks = FakeTaskRepository(FakeSyncEngine(clock: () => now));
  });

  LocalQuickAddService service({
    bool startDates = true,
    bool dateOnly = true,
    bool remindersHidden = true,
    bool todoist = false,
  }) => LocalQuickAddService(
    snapshot: QuickAddSnapshot(
      projects: [inbox],
      settings: UserSettings(
        quickAddDefaultReminders: const [Duration(minutes: -15)],
        quickAddMagicMode: todoist
            ? QuickAddMagicMode.todoist
            : QuickAddMagicMode.vikunja,
      ),
    ),
    tasks: tasks,
    labels: FakeLabelRepository(),
    users: FakeUserRepository(),
    now: () => now,
    dateOnly: dateOnly,
    remindersHidden: remindersHidden,
    startDates: startDates,
    random: ZeroRandom(),
  );

  DateTime day(int d, [int month = 12, int year = 2026]) =>
      DateTime(year, month, d);
  DateTime endOf(int d, [int month = 12, int year = 2026]) =>
      DateTime(year, month, d, 23, 59);

  test('a date without a marker is the start date, at 00:00', () {
    final plan = service().plan('Milch 9.12.2026');

    expect(plan.startDate, day(9).toUtc());
    expect(plan.dueDate, isNull);
    expect(plan.endDate, isNull);
    expect(plan.dateKind, TaskDateKind.start);
    expect(plan.title, 'Milch');
    expect(plan.reminders, isEmpty);
  });

  test('a relative word without a marker is the start date too', () {
    final plan = service().plan('Milch tomorrow');

    expect(plan.startDate, DateTime(2026, 10, 13).toUtc());
    expect(plan.dueDate, isNull);
    expect(plan.title, 'Milch');
  });

  test('S, D and E mark the date and leave the title clean', () {
    final start = service().plan('Milch S9.12.2026');
    expect(start.startDate, day(9).toUtc());
    expect(start.dueDate, isNull);
    expect(start.title, 'Milch');

    final due = service().plan('Milch d9.12.26');
    expect(due.dueDate, endOf(9).toUtc());
    expect(due.startDate, isNull);
    expect(due.dateKind, TaskDateKind.due);
    expect(due.title, 'Milch');

    final end = service().plan('E9.12.2026 Milch');
    expect(end.endDate, endOf(9).toUtc());
    expect(end.dueDate, isNull);
    expect(end.startDate, isNull);
    expect(end.title, 'Milch');
  });

  test('a marker works before a relative word', () {
    final plan = service().plan('Milch Dtomorrow');

    expect(plan.dueDate, DateTime(2026, 10, 13, 23, 59).toUtc());
    expect(plan.title, 'Milch');
  });

  test('a letter that is no marker stays in the title', () {
    final plan = service().plan('Eis kaufen');

    expect(plan.title, 'Eis kaufen');
    expect(plan.startDate, isNull);
    expect(plan.dueDate, isNull);
  });

  test('words that only look like a marker keep their title', () {
    for (final line in ['Vitamin D3.', 'Galaxy S24.', 'E10.', 'D3 may']) {
      final plan = service().plan(line);
      expect(plan.title, line, reason: line);
      expect(plan.startDate, isNull, reason: line);
      expect(plan.dueDate, isNull, reason: line);
      expect(plan.endDate, isNull, reason: line);
    }
  });

  test('a time or a weekday word is no marker, the date is the start', () {
    for (final (line, title) in [
      ('Milch Sat 3pm', 'Milch'),
      ('Eat 5pm', 'Eat'),
      ('Dat 9:00', 'Dat'),
      ('Sam 17.12.', 'Sam'),
      ('Dam 5.12.', 'Dam'),
    ]) {
      final plan = service().plan(line);
      expect(plan.dateKind, TaskDateKind.start, reason: line);
      expect(plan.dueDate, isNull, reason: line);
      expect(plan.endDate, isNull, reason: line);
      expect(plan.title, startsWith(title), reason: line);
    }
    expect(service().plan('Sam 17.12.').title, 'Sam');
    expect(service().plan('Sam 17.12.').startDate, day(17).toUtc());
    expect(
      service(dateOnly: false).plan('Milch Sat at 3pm').startDate,
      DateTime(2026, 10, 17, 15).toUtc(),
    );
  });

  test('an ordinal alone is the start date, no marker is read', () {
    final plan = service().plan('Eis 5th');

    expect(plan.title, 'Eis');
    expect(plan.dateKind, TaskDateKind.start);
    expect(plan.endDate, isNull);
  });

  test('"in N units" after a letter is no marker', () {
    for (final line in ['Ein 2 days', 'Sin 3 hours']) {
      final plan = service().plan(line);
      expect(plan.dateKind, TaskDateKind.start, reason: line);
      expect(plan.dueDate, isNull, reason: line);
      expect(plan.endDate, isNull, reason: line);
    }
  });

  test('a marker before a weekday works', () {
    final plan = service().plan('Milch Dfriday');

    expect(plan.dueDate, DateTime(2026, 10, 16, 23, 59).toUtc());
    expect(plan.title, 'Milch');
  });

  // This fork (#148): a number date has two equal separators.
  test('a real offer line: date at the end is the start, the rest stays', () {
    final plan = service().plan('1.49€/200g #Kaufland 09.02.26');

    expect(plan.startDate, DateTime(2026, 2, 9).toUtc());
    expect(plan.dueDate, isNull);
    expect(plan.title, '1.49€/200g #Kaufland');
  });

  test('the same offer line with a label of the Todoist syntax', () {
    final plan = service(todoist: true).plan('1.49€/200g @Kaufland 09.02.26');

    expect(plan.startDate, DateTime(2026, 2, 9).toUtc());
    expect(plan.title, '1.49€/200g');
    expect(plan.newLabels, ['Kaufland']);
  });

  test('numbers with one separator or a unit are no date', () {
    for (final line in [
      '2.50€/1.5kg',
      '1.5kg',
      '2.50€',
      '1.99€/500g',
      'Dose 3/4',
      'Dose 9/12',
      'Milch 9.12',
      'Milch 9.12/26',
      'Tabletten D3/4',
      'Tabletten S9.12',
      'Wurst D1.5kg',
      'Preis 2.99.',
      'Milch 1.50.',
      'Milch 32.12.',
      'Milch 9.13.',
      'Milch 0.5.',
    ]) {
      final plan = service().plan(line);
      expect(plan.title, line, reason: line);
      expect(plan.startDate, isNull, reason: line);
      expect(plan.dueDate, isNull, reason: line);
      expect(plan.endDate, isNull, reason: line);
    }
  });

  test('number dates with two separators', () {
    expect(service().plan('Milch 9.12.').startDate, day(9).toUtc());
    expect(service().plan('Milch 9.12.').title, 'Milch');
    expect(service().plan('Milch D9.12.').dueDate, endOf(9).toUtc());
    expect(service().plan('Milch D9.12.').title, 'Milch');
    for (final line in [
      'Milch 9/12/26',
      'Milch 9-12-26',
      'Milch 9.12.26',
      'Milch 9.12.2026',
      'Milch 2026-12-09',
      'Milch 09/12/2026',
    ]) {
      final plan = service().plan(line);
      expect(plan.startDate, day(9).toUtc(), reason: line);
      expect(plan.title, 'Milch', reason: line);
    }
    final marked = service().plan('Milch E9/12/26');
    expect(marked.endDate, endOf(9).toUtc());
    expect(marked.title, 'Milch');
  });

  test('day 31 and month 12 are the last real ones', () {
    final plan = service().plan('Milch 31.12.');

    expect(plan.startDate, DateTime(2026, 12, 31).toUtc());
    expect(plan.title, 'Milch');
  });

  test('a version of three numbers is a date by the rule', () {
    // Documented, not wished: 18.2.10 is 18 February 2010.
    final plan = service().plan('iOS 18.2.10');

    expect(plan.startDate, DateTime(2010, 2, 18).toUtc());
    expect(plan.title, 'iOS');
  });

  test('a year first date with slashes reads like the one with dashes', () {
    for (final line in ['Milch 2026/12/09', 'Milch 2026-12-09']) {
      final plan = service().plan(line);
      expect(plan.startDate, day(9).toUtc(), reason: line);
      expect(plan.title, 'Milch', reason: line);
    }
  });

  test('the date is marked as typed, with slashes too', () {
    expect(service().plan('Milch S9/12/26').parsed.datePhrases, ['S9/12/26']);
    expect(service().plan('Milch 9/12/26').parsed.datePhrases, ['9/12/26']);
  });

  test('with the switch off the parser reads a slash date its own way', () {
    final plan = service(startDates: false).plan('Dose 3/4');

    expect(plan.dueDate, isNotNull);
  });

  test('the marker is part of the date phrase for the colour marks', () {
    final plan = service().plan('Milch S9.12.2026');

    expect(plan.parsed.datePhrases, ['S9.12.2026']);
  });

  test('a due date still gets the default reminders when reminders are '
      'shown', () {
    final plan = service(remindersHidden: false).plan('Milch D9.12.2026');

    expect(plan.reminders, isNotEmpty);
    expect(
      service(remindersHidden: false).plan('Milch 9.12.2026').reminders,
      isEmpty,
    );
  });

  test('with the switch off a date is the due date, as upstream', () {
    final plan = service(
      startDates: false,
      dateOnly: false,
    ).plan('Milch tomorrow');

    expect(plan.dueDate, DateTime(2026, 10, 13, 12).toUtc());
    expect(plan.startDate, isNull);
    expect(plan.dateKind, TaskDateKind.due);
    // The marker is no upstream syntax: the line stays as typed.
    final marked = service(startDates: false).plan('Milch S9.12.2026');
    expect(marked.title, 'Milch S9.12.2026');
    expect(marked.startDate, isNull);
  });

  test('submit creates the task with its start date', () async {
    await service().submit('Milch 9.12.2026', fallbackProjectId: 4);

    final task = tasks.creates.single;
    expect(task.title, 'Milch');
    expect(task.startDate, day(9).toUtc());
    expect(task.dueDate, isNull);
    expect(task.reminders, isEmpty);
  });

  test('submit as a subtask (project fixed) sets start, due or end', () async {
    final quick = service();
    await quick.submit('a 9.12.2026', fallbackProjectId: 4, projectFixed: true);
    await quick.submit(
      'b E9.12.2026',
      fallbackProjectId: 4,
      projectFixed: true,
    );
    await quick.submit(
      'c D9.12.2026',
      fallbackProjectId: 4,
      projectFixed: true,
    );

    expect(tasks.creates[0].startDate, day(9).toUtc());
    expect(tasks.creates[1].endDate, endOf(9).toUtc());
    expect(tasks.creates[2].dueDate, endOf(9).toUtc());
  });
}
