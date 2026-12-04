import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/common/presentation/list_section_header.dart';
import 'package:vikunja_mobile/features/smart_lists/application/article_lists.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: "All open" and "Assigned to me" list articles, a main task
/// with its open subtasks, and the lists of projects count the same ones.
void main() {
  const me = User(id: 7, username: 'me');
  final now = DateTime(2026, 10, 10, 12);

  Task main(int id, String title, {bool done = false}) =>
      Task(id: id, title: title, projectId: 5, done: done);

  Task offer(int id, Task parent, {List<User> assignees = const []}) => Task(
    id: id,
    title: 'Offer $id',
    projectId: 5,
    assignees: assignees,
    relatedTasks: {
      TaskRelationKind.parentTask: [parent],
    },
  );

  late SyncFakes data;
  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 5, title: 'Shopping')];
  });

  Finder rows() => find.byType(TaskRow);
  int headerCounts(WidgetTester tester) => tester
      .widgetList<ListSectionHeader>(find.byType(ListSectionHeader))
      .fold(0, (sum, header) => sum + (header.count ?? 0));

  Finder count(String key, String text) =>
      find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));

  Future<void> openList(
    WidgetTester tester,
    String route, {
    bool articles = true,
  }) async {
    usePhoneSurface(tester);
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      topLevelCounts: articles,
    );
    containerOf(tester).read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
  }

  testWidgets('an open main task with three offers is one main row and '
      'three subtask rows, counted once', (tester) async {
    final milk = main(1, 'Milk');
    data.tasks.all = [
      milk,
      offer(2, milk),
      offer(3, milk),
      offer(4, milk),
      main(5, 'Butter'),
    ];
    await openList(tester, AppRoutes.allOpen);

    expect(rows(), findsNWidgets(5));
    expect(
      tester.widgetList<TaskRow>(rows()).where((row) => row.depth == 0),
      hasLength(2),
    );
    expect(
      tester.widgetList<TaskRow>(rows()).where((row) => row.depth == 1),
      hasLength(3),
    );
    expect(find.text('3 subtasks'), findsOneWidget);
    expect(headerCounts(tester), 2);

    // The same number in the list of projects.
    containerOf(tester).read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    expect(count('smart-all-open', '2'), findsOneWidget);
  });

  testWidgets('folding the subtasks hides their rows', (tester) async {
    final milk = main(1, 'Milk');
    data.tasks.all = [milk, offer(2, milk), offer(3, milk)];
    await openList(tester, AppRoutes.allOpen);
    expect(rows(), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('subtasks-toggle')));
    await tester.pumpAndSettle();
    expect(rows(), findsNWidgets(1));
  });

  testWidgets('a done main task with an open offer is listed, as done', (
    tester,
  ) async {
    final bread = main(10, 'Bread', done: true);
    data.tasks.all = [bread, offer(11, bread)];
    await openList(tester, AppRoutes.allOpen);

    final shown = tester.widgetList<TaskRow>(rows()).toList();
    expect(shown.map((row) => (row.task.id, row.depth, row.task.done)), [
      (10, 0, true),
      (11, 1, false),
    ]);
  });

  testWidgets('assigned to me: an article with only an offer assigned to me '
      'is listed whole, and counted', (tester) async {
    final milk = main(1, 'Milk');
    final butter = main(5, 'Butter');
    data.tasks.all = [
      milk,
      offer(2, milk, assignees: [me]),
      offer(3, milk),
      butter,
      offer(6, butter),
    ];
    await openList(tester, AppRoutes.assignedToMe);

    expect(tester.widgetList<TaskRow>(rows()).map((row) => row.task.id), [
      1,
      2,
      3,
    ]);

    containerOf(tester).read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    expect(count('smart-assigned', '1'), findsOneWidget);
    expect(count('smart-all-open', '2'), findsOneWidget);
  });

  testWidgets('not started tasks are left out of the list and its count', (
    tester,
  ) async {
    data.tasks.all = [
      main(1, 'Milk'),
      main(2, 'Later').copyWith(startDate: now.add(const Duration(days: 3))),
    ];
    await openList(tester, AppRoutes.allOpen);
    expect(rows(), findsOneWidget);

    containerOf(tester).read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    expect(count('smart-all-open', '1'), findsOneWidget);
  });

  testWidgets('switched off, the lists show every open task flat', (
    tester,
  ) async {
    final milk = main(1, 'Milk');
    data.tasks.all = [milk, offer(2, milk), offer(3, milk)];
    await openList(tester, AppRoutes.allOpen, articles: false);

    expect(rows(), findsNWidgets(3));
    expect(
      tester.widgetList<TaskRow>(rows()).every((row) => row.depth == 0),
      isTrue,
    );
    expect(find.text('3 subtasks'), findsNothing);
  });

  group('articleCount', () {
    test('counts the shown articles, or every open one when switched off', () {
      final milk = main(1, 'Milk');
      final later = main(
        2,
        'Later',
      ).copyWith(startDate: now.add(const Duration(days: 3)));
      final articles = [
        (
          task: milk,
          openBelow: [
            offer(3, milk, assignees: [me]),
          ],
        ),
        (task: later, openBelow: <Task>[]),
      ];
      expect(articleCount(articles, now: now, byStart: true), 1);
      expect(articleCount(articles, now: now, byStart: false), 2);
      expect(articleCount(articles, now: now, byStart: true, person: 7), 1);
      expect(articleCount(articles, now: now, byStart: false, person: 7), 1);
      expect(articleCount(articles, now: now, byStart: true, person: 8), 0);
    });
  });

  group('groupArticlesByDueDate', () {
    test('sorts by the main task, else the earliest open offer', () {
      final noon = DateTime(2026, 10, 10, 12);
      final milk = main(1, 'Milk');
      final butter = main(
        2,
        'Butter',
      ).copyWith(dueDate: noon.add(const Duration(days: 30)));
      final sections = groupArticlesByDueDate(
        [milk, butter, main(3, 'Salt')],
        {
          1: [
            offer(
              4,
              milk,
            ).copyWith(dueDate: noon.add(const Duration(days: 40))),
            offer(
              5,
              milk,
            ).copyWith(dueDate: noon.subtract(const Duration(days: 1))),
          ],
        },
        noon,
      );
      expect(
        [
          for (final s in sections)
            '${s.group.name}: ${[for (final t in s.tasks) t.id]}',
        ],
        ['overdue: [1]', 'later: [2]', 'noDueDate: [3]'],
      );
      // The main task itself is handed back, not a copy with a due date.
      expect(sections.first.tasks.single.dueDate, isNull);
    });
  });
}
