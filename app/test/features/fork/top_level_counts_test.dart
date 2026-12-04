import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/db/app_database.dart'
    show AppDatabase, TaskRelationsCompanion;
import 'package:vikunja_mobile/features/projects/presentation/project_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';
import '../../helpers/test_database.dart';

/// This fork (#17): the open counts of a project leave out the subtasks
/// nested below its tasks, the offers of a shopping list.
void main() {
  const milk = Task(id: 1, title: 'Milk', projectId: 5);
  const butter = Task(id: 2, title: 'Butter', projectId: 5);
  const elsewhere = Task(id: 9, title: 'Elsewhere', projectId: 6);

  Task offer(int id, Task parent, {int projectId = 5, bool done = false}) =>
      Task(
        id: id,
        title: 'Offer $id',
        projectId: projectId,
        done: done,
        relatedTasks: {
          TaskRelationKind.parentTask: [parent],
        },
      );

  group('TasksDao', () {
    late AppDatabase db;
    setUp(() => db = testDatabase());

    Future<void> upsert(List<Task> tasks) =>
        db.tasksDao.upsertAll(tasks, syncRunId: 'run-1');

    test(
      'topLevelOnly leaves out what is nested below a task of the same '
      'project; a parent in another project leaves its subtask on top',
      () async {
        await upsert([
          milk,
          butter.copyWith(done: true),
          elsewhere,
          offer(3, milk),
          offer(4, milk, done: true),
          offer(5, butter),
          // Its parent is in project 6: the list of 5 shows it on top.
          offer(6, elsewhere),
        ]);

        expect(
          await db.tasksDao.watchProjectProgress(5, topLevelOnly: true).first,
          (done: 1, total: 3),
        );
        expect(
          await db.tasksDao.watchOpenTaskCounts(topLevelOnly: true).first,
          {5: 2, 6: 1},
        );
        // The open tasks of the smart lists' counts, the same ones.
        expect([
          for (final task
              in await db.tasksDao.watchOpenTasks(topLevelOnly: true).first)
            task.id,
        ], unorderedEquals([1, 9, 6]));
        // Off, as upstream: every task.
        expect(await db.tasksDao.watchProjectProgress(5).first, (
          done: 2,
          total: 6,
        ));
        expect(await db.tasksDao.watchOpenTaskCounts().first, {5: 4, 6: 1});
      },
    );

    test('the counts follow a task becoming a subtask', () async {
      await upsert([milk, butter]);
      final counts = <Map<int, int>>[];
      final subscription = db.tasksDao
          .watchOpenTaskCounts(topLevelOnly: true)
          .listen(counts.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(counts.last, {5: 2});

      await upsert([offer(2, milk).copyWith(title: 'Butter')]);
      await pumpEventQueue();
      expect(counts.last, {5: 1});
    });

    test('the counts follow a relation written alone, as a subtask '
        'moved here', () async {
      await upsert([milk, butter]);
      final counts = <Map<int, int>>[];
      final subscription = db.tasksDao
          .watchOpenTaskCounts(topLevelOnly: true)
          .listen(counts.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      await db
          .into(db.taskRelations)
          .insert(
            TaskRelationsCompanion.insert(
              taskId: 2,
              otherTaskId: 1,
              kind: TaskRelationKind.parentTask.wireName,
            ),
          );
      await pumpEventQueue();
      expect(counts.last, {5: 1});
    });
  });

  group('the app', () {
    final now = DateTime(2026, 10, 10, 12);
    late SyncFakes data;

    setUp(() {
      data = SyncFakes(now: now);
      data.projects.all = [sampleProject(id: 5, title: 'Shopping')];
      data.tasks.all = [milk, butter, offer(3, milk), offer(4, butter)];
    });

    testWidgets("a project's open count and its row count only the tasks on "
        'top', (tester) async {
      usePhoneSurface(tester);
      await pumpSignedInApp(tester, sync: data, now: now, topLevelCounts: true);
      await openTab(tester, en.tabProjects);
      expect(
        tester
            .widget<ProjectRow>(find.widgetWithText(ProjectRow, 'Shopping'))
            .openTaskCount,
        2,
      );

      containerOf(tester).read(appRouterProvider).go(AppRoutes.project(5));
      await tester.pumpAndSettle();
      expect(find.text(en.projectOpenCount(2)), findsOneWidget);
    });

    testWidgets('the smart lists count only the tasks on top', (tester) async {
      usePhoneSurface(tester);
      const me = User(id: 7, username: 'me');
      data.tasks.all = [
        milk.copyWith(assignees: [me]),
        butter,
        offer(3, milk).copyWith(assignees: [me]),
        offer(4, butter),
      ];
      await pumpSignedInApp(tester, sync: data, now: now, topLevelCounts: true);
      await openTab(tester, en.tabProjects);

      Finder count(String key, String text) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.text(text),
      );
      expect(count('smart-all-open', '2'), findsOneWidget);
      expect(count('smart-assigned', '1'), findsOneWidget);
    });

    testWidgets('switched off, the smart lists count every open task', (
      tester,
    ) async {
      usePhoneSurface(tester);
      const me = User(id: 7, username: 'me');
      data.tasks.all = [
        milk.copyWith(assignees: [me]),
        offer(3, milk).copyWith(assignees: [me]),
      ];
      await pumpSignedInApp(tester, sync: data, now: now);
      await openTab(tester, en.tabProjects);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('smart-assigned')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('switched off, as upstream, they count every task', (
      tester,
    ) async {
      usePhoneSurface(tester);
      await pumpSignedInApp(tester, sync: data, now: now);
      containerOf(tester).read(appRouterProvider).go(AppRoutes.project(5));
      await tester.pumpAndSettle();
      expect(find.text(en.projectOpenCount(4)), findsOneWidget);
    });
  });
}
