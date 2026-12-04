import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_mobile/features/tasks/application/task_validity.dart';

import '../../../helpers/sample_data.dart';

void main() {
  final now = DateTime(2026, 12, 4, 10);

  test('a task without a start date has started', () {
    expect(startsAfter(sampleTask(id: 1, title: 'Bread'), now), isFalse);
  });

  test('a task starting right now has started', () {
    expect(
      startsAfter(sampleTask(id: 1, title: 'Bread', start: now), now),
      isFalse,
    );
  });

  test('a task that started before has started', () {
    final task = sampleTask(
      id: 1,
      title: 'Bread',
      start: now.subtract(const Duration(minutes: 1)),
    );
    expect(startsAfter(task, now), isFalse);
  });

  test('a task starting later starts after now, even with its end gone', () {
    final task = sampleTask(
      id: 1,
      title: 'Bread',
      start: now.add(const Duration(minutes: 1)),
      end: now.subtract(const Duration(days: 1)),
    );
    expect(startsAfter(task, now), isTrue);
  });
}
