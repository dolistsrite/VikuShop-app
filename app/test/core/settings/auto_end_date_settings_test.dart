import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_mobile/core/settings/auto_end_date_settings.dart';

/// This fork (#65): the end a new start gets. The clock-change cases only
/// cross one where the tests run in such a zone, as with
/// `TZ=Europe/Berlin`; elsewhere they check the plain days.
void main() {
  void expectSunday(DateTime end, int year, int month, int day) {
    expect(end.isUtc, isFalse);
    expect((end.year, end.month, end.day), (year, month, day));
    expect((end.hour, end.minute), (23, 59));
    expect(end.weekday, DateTime.sunday);
  }

  test("Monday to Saturday end on the same week's Sunday at 23:59", () {
    // Monday, 30 November 2026 to Saturday, 5 December.
    for (var day = 30; day <= 35; day++) {
      final start = DateTime(2026, 11, day, 9, 30);
      expect(start.weekday, isNot(DateTime.sunday));
      expectSunday(sundayAfter(start), 2026, 12, 6);
    }
  });

  test('a Sunday ends on the next Sunday', () {
    expectSunday(sundayAfter(DateTime(2026, 12, 6)), 2026, 12, 13);
    expectSunday(sundayAfter(DateTime(2026, 12, 6, 23, 59)), 2026, 12, 13);
  });

  test('across the turn of the year', () {
    // Thursday, 31 December 2026.
    expectSunday(sundayAfter(DateTime(2026, 12, 31, 18)), 2027, 1, 3);
  });

  test('a UTC start counts by its local day', () {
    final start = DateTime.utc(2026, 12, 2, 12);
    final local = start.toLocal();
    final end = sundayAfter(start);
    expect(end.difference(local).inDays, lessThan(7));
    expect(end.isAfter(local), isTrue);
    expect(end.weekday, DateTime.sunday);
  });

  test('around the clock changes the Sunday keeps 23:59', () {
    // Europe's summer time ends on Sunday, 25 October 2026 and starts on
    // Sunday, 28 March 2027.
    expectSunday(sundayAfter(DateTime(2026, 10, 19, 10)), 2026, 10, 25);
    expectSunday(sundayAfter(DateTime(2026, 10, 24, 22)), 2026, 10, 25);
    expectSunday(sundayAfter(DateTime(2026, 10, 25, 1)), 2026, 11, 1);
    expectSunday(sundayAfter(DateTime(2027, 3, 24, 8)), 2027, 3, 28);
    expectSunday(sundayAfter(DateTime(2027, 3, 28, 12)), 2027, 4, 4);
  });
}
