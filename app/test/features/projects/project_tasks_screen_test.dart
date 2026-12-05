import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/auth/session_manager.dart';
import 'package:vikunja_mobile/core/repositories/task_lists.dart';
import 'package:vikunja_mobile/core/settings/subtask_display_settings.dart';
import 'package:vikunja_mobile/core/sync/sync_status.dart';
import 'package:vikunja_mobile/features/common/presentation/data_failure_card.dart';
import 'package:vikunja_mobile/features/common/presentation/list_section_header.dart';
import 'package:vikunja_mobile/features/common/presentation/loading_placeholder.dart';
import 'package:vikunja_mobile/features/common/presentation/project_icon.dart';
import 'package:vikunja_mobile/features/projects/presentation/project_list_body.dart';
import 'package:vikunja_mobile/features/projects/presentation/reorder_slot.dart';
import 'package:vikunja_mobile/features/sync/presentation/offline_notice.dart';
import 'package:vikunja_mobile/features/tasks/presentation/selected_task_highlight.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;
  final listView = sampleListView(id: 11, projectId: 1);
  final everything = sampleListView(
    id: 12,
    projectId: 1,
    title: 'Everything',
    position: 200,
    filter: '',
  );
  final urgent = sampleListView(
    id: 13,
    projectId: 1,
    title: 'Urgent',
    position: 300,
    filter: 'priority >= 4',
  );
  const kanban = ProjectView(
    id: 14,
    projectId: 1,
    title: 'Kanban',
    kind: ProjectViewKind.kanban,
    position: 400,
  );

  Project work({List<ProjectView>? views}) => sampleProject(
    id: 1,
    title: 'Work',
    views: views ?? [listView, everything, urgent, kanban],
  );

  List<Task> tasks() => [
    sampleTask(id: 1, title: 'Parent', subtaskIds: [2, 3]),
    sampleTask(id: 2, title: 'Open child', parentIds: [1], subtaskIds: [4]),
    sampleTask(
      id: 3,
      title: 'Done child',
      parentIds: [1],
      done: true,
      doneAt: now,
    ),
    sampleTask(id: 4, title: 'Grandchild', projectId: 2, parentIds: [2]),
    sampleTask(
      id: 5,
      title: 'Done parent',
      subtaskIds: [6],
      done: true,
      doneAt: now.subtract(const Duration(days: 1)),
    ),
    sampleTask(id: 6, title: 'Orphan', parentIds: [5]),
    sampleTask(id: 7, title: 'Seven', priority: TaskPriority.urgent),
    sampleTask(id: 8, title: 'Eight'),
    sampleTask(id: 9, title: 'Done nine', done: true, doneAt: now),
  ];

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [
      work(),
      sampleProject(id: 2, title: 'Home', hexColor: '1973ff'),
    ];
    data.tasks.all = tasks();
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(positions: const {7: 1, 1: 2, 8: 3, 6: 4}, loadedAt: now),
    );
  });

  Future<void> pumpProject(
    WidgetTester tester, {
    int id = 1,
    int? viewId,
    bool compactViewControls = false,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 2400));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      compactViewControls: compactViewControls,
    );
    containerOf(tester)
        .read(appRouterProvider)
        .go(AppRoutes.project(id, viewId: viewId));
    await tester.pumpAndSettle();
  }

  List<(String, int)> rows(WidgetTester tester) => [
    for (final row in tester.widgetList<TaskRow>(find.byType(TaskRow)))
      (row.task.title, row.depth),
  ];

  List<String> sectionTitles(WidgetTester tester) => [
    for (final header in tester.widgetList<ListSectionHeader>(
      find.byType(ListSectionHeader),
    ))
      header.title,
    // This fork's done part has a pill in place of its heading.
    for (final _ in tester.widgetList<DonePill>(find.byType(DonePill)))
      en.projectTasksDoneSection,
  ];

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip(en.moreActions));
    await tester.pumpAndSettle();
  }

  Future<void> refreshFromMenu(WidgetTester tester) async {
    await openMenu(tester);
    await tester.tap(find.text(en.refresh));
    await tester.pumpAndSettle();
  }

  final showDoneChip = find.widgetWithText(FilterChip, en.projectShowDoneChip);

  Future<void> toggleShowDone(WidgetTester tester) async {
    await tester.tap(showDoneChip);
    await tester.pumpAndSettle();
  }

  // The tabs scroll when their titles do not fit.
  Future<void> selectView(WidgetTester tester, String title) async {
    final tab = find.widgetWithText(Tab, title);
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
  }

  String selectedView(WidgetTester tester) {
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    return (bar.tabs[bar.controller!.index] as Tab).text!;
  }

  testWidgets("shows the list view's open tasks in its positions, each "
      'followed by its subtasks', (tester) async {
    await pumpProject(tester);

    expect(find.widgetWithText(AppBar, 'Work'), findsOneWidget);
    expect(rows(tester), [
      ('Seven', 0),
      ('Parent', 0),
      ('Open child', 1),
      ('Grandchild', 2),
      ('Done child', 1),
      ('Eight', 0),
      ('Orphan', 0),
    ]);
    // A subtask from another project names it, after a folder in its
    // colour.
    final grandchild = find.ancestor(
      of: find.text('Grandchild'),
      matching: find.byType(TaskRow),
    );
    expect(
      find.descendant(of: grandchild, matching: find.text('Home')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.descendant(
                of: grandchild,
                matching: find.byType(ProjectIcon),
              ),
              matching: find.byType(Icon),
            ),
          )
          .color,
      const Color(0xFF1973FF),
    );
    expect(
      find.descendant(
        of: find.byType(TaskRow),
        matching: find.byType(ProjectIcon),
      ),
      findsOneWidget,
    );
    // No row shows its identifier.
    expect(find.textContaining('#'), findsNothing);
    expect(
      tester.widget<Text>(find.text('Done child')).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(sectionTitles(tester), isEmpty);
    // Downloaded just now: nothing to fetch.
    expect(data.tasks.projectListRefreshes, isEmpty);
  });

  testWidgets("under the title the project's own tasks say how many are "
      'open', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpProject(tester);

    // Tasks 1 to 9 without 4, which is in another project; 3 of them done.
    // This fork says how many are open, without a bar.
    expect(find.text(en.projectOpenCount(5)), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
    expect(find.bySemanticsLabel(en.projectOpenCount(5)), findsOneWidget);
    expect(
      find.widgetWithText(FloatingActionButton, en.newTask),
      findsOneWidget,
    );

    data.tasks.all = [
      for (final task in data.tasks.all)
        if (task.id == 8) task.copyWith(done: true) else task,
    ];
    await tester.pumpAndSettle();
    expect(find.text(en.projectOpenCount(4)), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the tabs follow views added and removed while open', (
    tester,
  ) async {
    await pumpProject(tester);
    expect(find.byType(Tab), findsNWidgets(4));

    data.projects.all = [
      work(views: [listView, kanban]),
      sampleProject(id: 2, title: 'Home', hexColor: '1973ff'),
    ];
    await tester.pumpAndSettle();
    expect(find.byType(Tab), findsNWidgets(2));
    expect(selectedView(tester), en.projectViewList);

    await selectView(tester, en.projectViewKanban);
    expect(selectedView(tester), en.projectViewKanban);
    expect(find.byType(TaskRow), findsNothing);

    data.projects.all = [
      work(views: [listView]),
      sampleProject(id: 2, title: 'Home', hexColor: '1973ff'),
    ];
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(TaskRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a project without tasks shows no progress', (tester) async {
    data.tasks.all = [];
    await pumpProject(tester);

    expect(find.text(en.projectProgressDone(0, 0)), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
  });

  testWidgets('nested rows are indented, at most four levels deep', (
    tester,
  ) async {
    data.tasks.all = [
      for (var i = 1; i <= 6; i++)
        sampleTask(
          id: i,
          title: 'Level ${i - 1}',
          parentIds: [if (i > 1) i - 1],
          subtaskIds: [if (i < 6) i + 1],
        ),
    ];
    await pumpProject(tester);

    double start(String title) => tester
        .getTopLeft(
          find.descendant(
            of: find.widgetWithText(TaskRow, title),
            matching: find.byTooltip(en.taskMarkDone),
          ),
        )
        .dx;
    expect(start('Level 1') - start('Level 0'), 16);
    expect(start('Level 4') - start('Level 0'), 64);
    expect(start('Level 5'), start('Level 4'));
  });

  testWidgets('a stale download fetches the view again when it opens, '
      'quietly when that fails, joining a sync under way', (tester) async {
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.subtract(const Duration(minutes: 6)),
      ),
    );
    data.tasks.refreshProjectListFailure = const ServerFailure(502);
    await pumpProject(tester);

    expect(data.tasks.projectListRefreshes, [(1, 11)]);
    expect(data.engine.refreshCalls, 1);
    expect(data.engine.refreshInNewRunCalls, 0);
    expect(find.byType(DataFailureCard), findsNothing);
    expect(rows(tester).first, ('Eight', 0));
  });

  testWidgets('a download stamped ahead of the clock, which was set back '
      'since, fetches the view again when it opens', (tester) async {
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.add(const Duration(hours: 2)),
      ),
    );
    await pumpProject(tester);

    expect(data.tasks.projectListRefreshes, [(1, 11)]);
  });

  testWidgets('a view never downloaded fetches its positions when it opens', (
    tester,
  ) async {
    data.tasks.setSnapshot('view:11', const ListSnapshot());
    data.tasks.onRefreshProjectList = (projectId, viewId) async =>
        data.tasks.setSnapshot(
          'view:11',
          ListSnapshot(positions: const {8: 1, 7: 2}, loadedAt: now),
        );
    await pumpProject(tester);

    expect(data.tasks.projectListRefreshes, [(1, 11)]);
    expect(rows(tester).map((row) => row.$1).take(3), [
      // Not in the download: first, newest first.
      'Orphan',
      'Parent',
      'Open child',
    ]);
    expect(rows(tester).where((row) => row.$2 == 0).map((row) => row.$1), [
      'Orphan',
      'Parent',
      'Eight',
      'Seven',
    ]);
  });

  testWidgets('a refresh downloads the view; a failure keeps the rows with '
      'a notice', (tester) async {
    await pumpProject(tester);
    data.tasks.refreshProjectListFailure = const Forbidden(code: 3004);

    await refreshFromMenu(tester);

    expect(data.tasks.projectListRefreshes, [(1, 11)]);
    expect(find.byType(TaskRow), findsNWidgets(7));
    expect(
      find.text(en.dataFailureForbidden('tasks.example.org')),
      findsOneWidget,
    );

    data.tasks.refreshProjectListFailure = null;
    await tester.tap(find.text(en.retry));
    await tester.pumpAndSettle();
    expect(find.byType(DataFailureCard), findsNothing);
    expect(data.tasks.projectListRefreshes, hasLength(2));
    expect(data.engine.refreshInNewRunCalls, 2);
  });

  testWidgets('a refresh that fails after the user switched views says '
      'nothing in the other view', (tester) async {
    await pumpProject(tester);
    final held = Completer<void>();
    data.tasks.onRefreshProjectList = (_, viewId) async {
      if (viewId == 11) await held.future;
    };

    await openMenu(tester);
    await tester.tap(find.text(en.refresh));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await selectView(tester, 'Everything');
    held.completeError(const Forbidden(code: 3004));
    await tester.pumpAndSettle();

    expect(selectedView(tester), 'Everything');
    expect(find.byType(DataFailureCard), findsNothing);
    expect(
      find.text(en.dataFailureForbidden('tasks.example.org')),
      findsNothing,
    );
    await openMenu(tester);
    final refreshItem = tester.widget<PopupMenuItem<Object?>>(
      find.ancestor(
        of: find.text(en.refresh),
        matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      ),
    );
    expect(refreshItem.enabled, isTrue);
  });

  testWidgets('offline, the saved tasks stay under the banner', (tester) async {
    await pumpProject(tester);
    data.engine.onRefresh = () async =>
        throw const NetworkFailure(NetworkProblem.unreachable);

    await pullToRefresh(tester, find.byType(CustomScrollView));

    expect(find.byType(TaskRow), findsNWidgets(7));
    expect(
      find.textContaining(en.offlineNotice, findRichText: true),
      findsOneWidget,
    );
    expect(find.byType(OfflineNotice), findsNothing);
    expect(find.byType(DataFailureCard), findsNothing);
  });

  testWidgets('the tabs offer the list and kanban views and keep the one '
      'picked, saved for the project', (tester) async {
    await pumpProject(tester);

    expect(find.byType(Tab), findsNWidgets(4));
    expect(find.widgetWithText(Tab, en.projectViewList), findsOneWidget);
    expect(find.widgetWithText(Tab, en.projectViewKanban), findsOneWidget);
    expect(selectedView(tester), en.projectViewList);

    await selectView(tester, 'Everything');

    expect(data.listPreferences.saves, ['lastView 1']);
    expect(data.listPreferences.lastViews, {1: 12});
    expect(data.listPreferences.lastProject, 1);
    expect(selectedView(tester), 'Everything');
    // Without a filter the done tasks show below, the open child of the
    // done parent under it.
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    expect(rows(tester).sublist(rows(tester).length - 3), [
      ('Done nine', 0),
      ('Done parent', 0),
      ('Orphan', 1),
    ]);
    expect(data.tasks.projectListRefreshes, [(1, 12)]);
  });

  testWidgets('the done part folds away under its heading and opens '
      'again, remembered for the view', (tester) async {
    await pumpProject(tester);
    await selectView(tester, 'Everything');
    final toggle = find.byKey(const ValueKey('done-section-toggle'));

    expect(find.byTooltip(en.projectTasksDoneSectionHide), findsOneWidget);
    expect(find.text('Done nine'), findsOneWidget);

    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(data.listPreferences.saves.last, 'view view:12');
    expect(data.listPreferences.views['view:12']?.doneCollapsed, isTrue);
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    expect(find.text('Done nine'), findsNothing);
    expect(find.text('Done parent'), findsNothing);
    expect(find.byTooltip(en.projectTasksDoneSectionShow), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:12']?.doneCollapsed, isFalse);
    expect(rows(tester).sublist(rows(tester).length - 3), [
      ('Done nine', 0),
      ('Done parent', 0),
      ('Orphan', 1),
    ]);
  });

  testWidgets('a row folds its subtasks away below its texts and shows '
      'them again, remembered for the view', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpProject(tester);
    final parentToggle = find.descendant(
      of: find.ancestor(
        of: find.text('Parent'),
        matching: find.byType(TaskRow),
      ),
      matching: find.byKey(const ValueKey('subtasks-toggle')),
    );

    expect(
      find.descendant(of: parentToggle, matching: find.text('2 subtasks')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(parentToggle),
      isSemantics(isButton: true, isExpanded: true, hasExpandedState: true),
    );
    // Only rows with subtasks get the button.
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Seven'),
          matching: find.byType(TaskRow),
        ),
        matching: find.byKey(const ValueKey('subtasks-toggle')),
      ),
      findsNothing,
    );

    await tester.tap(parentToggle);
    await tester.pumpAndSettle();

    expect(rows(tester), [
      ('Seven', 0),
      ('Parent', 0),
      ('Eight', 0),
      ('Orphan', 0),
    ]);
    expect(data.listPreferences.saves, ['view view:11']);
    expect(data.listPreferences.views['view:11']?.foldedTaskIds, {1});
    expect(
      tester.getSemantics(parentToggle),
      isSemantics(isButton: true, isExpanded: false, hasExpandedState: true),
    );

    await tester.tap(parentToggle);
    await tester.pumpAndSettle();

    expect(rows(tester).sublist(1, 5), [
      ('Parent', 0),
      ('Open child', 1),
      ('Grandchild', 2),
      ('Done child', 1),
    ]);
    expect(data.listPreferences.views['view:11']?.foldedTaskIds, isEmpty);
    semantics.dispose();
  });

  testWidgets('with subtasks shown only on the task page, the list shows '
      'the top-level tasks with their number of subtasks and no button', (
    tester,
  ) async {
    await pumpProject(tester);
    await containerOf(tester)
        .read(subtaskDisplayChoiceProvider.notifier)
        .set(SubtaskDisplay.detail);
    await tester.pumpAndSettle();

    expect(rows(tester), [
      ('Seven', 0),
      ('Parent', 0),
      ('Eight', 0),
      ('Orphan', 0),
    ]);
    expect(find.byKey(const ValueKey('subtasks-toggle')), findsNothing);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Parent'),
          matching: find.byType(TaskRow),
        ),
        matching: find.text('2 subtasks'),
      ),
      findsOneWidget,
    );
    // Nothing is stored for the view: the setting folds them all.
    expect(data.listPreferences.saves, isEmpty);

    await containerOf(tester)
        .read(subtaskDisplayChoiceProvider.notifier)
        .set(SubtaskDisplay.list);
    await tester.pumpAndSettle();

    expect(rows(tester).sublist(1, 5), [
      ('Parent', 0),
      ('Open child', 1),
      ('Grandchild', 2),
      ('Done child', 1),
    ]);
  });

  testWidgets('compact, favorites first and start date reached are ticked '
      'in the Options sheet, whose chip shows while one is on', (tester) async {
    await pumpProject(tester, compactViewControls: true);

    final options = find.byKey(const ValueKey('project-options-chip'));
    expect(
      find.widgetWithText(FilterChip, en.projectFavoritesFirstChip),
      findsNothing,
    );
    expect(tester.widget<FilterChip>(options).selected, isFalse);

    await tester.ensureVisible(options);
    await tester.pumpAndSettle();
    await tester.tap(options);
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectFavoritesFirstChip).last);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.favoritesFirst, isTrue);
    expect(tester.widget<FilterChip>(options).selected, isTrue);
  });

  testWidgets('compact, the views are a chip at the end of the controls '
      'instead of tabs, and the sort chip says Sort', (tester) async {
    await pumpProject(tester, compactViewControls: true);

    expect(find.byType(Tab), findsNothing);
    final views = find.byKey(const ValueKey('project-views-chip'));
    expect(views, findsOneWidget);
    expect(find.widgetWithText(ActionChip, en.projectSortChip), findsOneWidget);
    expect(
      tester.getTopRight(views).dx,
      greaterThan(tester.getTopRight(showDoneChip).dx),
    );

    await tester.tap(views);
    await tester.pumpAndSettle();
    expect(find.text(en.projectViewsChip), findsWidgets);
    await tester.tap(find.text('Kanban').last);
    await tester.pumpAndSettle();

    // A board has no controls of its own; the chip stays to switch back.
    expect(find.widgetWithText(ActionChip, en.projectSortChip), findsNothing);
    expect(views, findsOneWidget);
  });

  testWidgets('compact, the chips are text only and all fit beside the '
      'views chip', (tester) async {
    await pumpProject(tester, compactViewControls: true);

    expect(tester.widget<FilterChip>(showDoneChip).showCheckmark, isFalse);
    final sort = find.widgetWithText(ActionChip, en.projectSortChip);
    final views = find.byKey(const ValueKey('project-views-chip'));
    for (final chip in [sort, views]) {
      expect(tester.widget<ActionChip>(chip).avatar, isNull);
    }
    expect(tester.getTopRight(sort).dx, lessThan(tester.getTopLeft(views).dx));
  });

  testWidgets('compact at a large text size, the views chip cuts its label '
      'short instead of running over the edge', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.12;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpProject(tester, compactViewControls: true);

    expect(tester.takeException(), isNull);
    final views = find.byKey(const ValueKey('project-views-chip'));
    expect(
      tester.getTopRight(views).dx,
      lessThanOrEqualTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
      ),
    );
  });

  testWidgets('switching views keeps the tabs and the rows on screen while '
      'the other view loads', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpProject(tester);

    await tester.tap(find.widgetWithText(Tab, 'Everything'));
    await tester.pump();

    expect(find.byType(Tab), findsNWidgets(4));
    expect(selectedView(tester), 'Everything');
    expect(find.byType(LoadingPlaceholder), findsNothing);
    expect(find.byType(TaskRow), findsWidgets);

    await tester.pumpAndSettle();
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    semantics.dispose();
  });

  testWidgets('a view that fails to load keeps the tabs to go back', (
    tester,
  ) async {
    data.tasks.projectListErrors[13] = const ServerFailure(500);
    await pumpProject(tester);

    await selectView(tester, 'Urgent');
    // Retried a while first; the other view's rows do not stand in.
    expect(find.byType(TaskRow), findsNothing);
    expect(find.byType(Tab), findsNWidgets(4));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 7));
    }
    expect(find.byType(DataFailureCard), findsOneWidget);
    expect(find.byType(Tab), findsNWidgets(4));

    await selectView(tester, en.projectViewList);
    expect(find.byType(DataFailureCard), findsNothing);
    expect(rows(tester).first, ('Seven', 0));
  });

  testWidgets('opened again, a project starts on the view it was last left '
      'in, and only that one downloads', (tester) async {
    await pumpProject(tester);
    await selectView(tester, 'Everything');

    containerOf(tester).read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    // A stale default view would download if it showed for a moment.
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.subtract(const Duration(days: 1)),
      ),
    );
    data.tasks.projectListRefreshes.clear();
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(1));
    await tester.pumpAndSettle();

    expect(selectedView(tester), 'Everything');
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    expect(data.tasks.projectListRefreshes, [(1, 12)]);
    expect(data.listPreferences.saves, ['lastView 1']);
  });

  testWidgets('until the view last left in is read, no other view shows or '
      'downloads', (tester) async {
    final held = Completer<void>();
    data.listPreferences
      ..lastViews[1] = 12
      ..lastViewsHeld = held.future;
    data.tasks.setSnapshot(
      'view:11',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.subtract(const Duration(days: 1)),
      ),
    );
    usePhoneSurface(tester, logicalSize: const Size(400, 2400));
    await pumpSignedInApp(tester, sync: data, now: now);
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TaskRow), findsNothing);
    expect(data.tasks.projectListRefreshes, isEmpty);

    held.complete();
    await tester.pumpAndSettle();
    expect(selectedView(tester), 'Everything');
    expect(data.tasks.projectListRefreshes, [(1, 12)]);
  });

  testWidgets('a view last left in that was deleted opens the default view', (
    tester,
  ) async {
    data.listPreferences.lastViews[1] = 99;
    await pumpProject(tester);

    expect(selectedView(tester), en.projectViewList);
    expect(rows(tester).first, ('Seven', 0));
  });

  testWidgets('another project opens on its own default view', (tester) async {
    data.projects.all = [
      ...data.projects.all,
      sampleProject(
        id: 3,
        title: 'Garden',
        views: [
          sampleListView(id: 31, projectId: 3),
          sampleListView(id: 32, projectId: 3, title: 'All', position: 200),
        ],
      ),
    ];
    data.listPreferences.lastViews[1] = 12;
    await pumpProject(tester, id: 3);

    expect(selectedView(tester), en.projectViewList);
  });

  testWidgets('opens on the view the route names', (tester) async {
    data.listPreferences.lastViews[1] = 13;
    await pumpProject(tester, viewId: 12);

    // Only the view shown downloads.
    expect(data.tasks.projectListRefreshes, [(1, 12)]);

    expect(selectedView(tester), 'Everything');
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    expect(data.listPreferences.saves, isEmpty);
  });

  testWidgets('a view the project lacks opens its first view', (tester) async {
    await pumpProject(tester, viewId: 99);

    expect(selectedView(tester), en.projectViewList);
    expect(rows(tester).first, ('Seven', 0));
  });

  testWidgets('a route view the project lacks opens the view last left in', (
    tester,
  ) async {
    data.listPreferences.lastViews[1] = 13;
    await pumpProject(tester, viewId: 99);

    expect(selectedView(tester), 'Urgent');
  });

  testWidgets('a view whose filter the device evaluates lists its matches '
      'in their positions, done ones too, without a note', (tester) async {
    data.tasks
      ..setSnapshot(
        'view:13',
        ListSnapshot(positions: const {8: 1, 7: 2, 9: 3}, loadedAt: now),
      )
      ..setViewMatches(13, {7, 8, 9});
    await pumpProject(tester, viewId: 13);

    expect(rows(tester), [('Eight', 0), ('Seven', 0), ('Done nine', 0)]);
    expect(find.textContaining('priority >= 4'), findsNothing);
  });

  testWidgets('such a view needs no download to show its matches, and says '
      'when nothing matches', (tester) async {
    data.tasks
      ..refreshProjectListFailure = const NetworkFailure(
        NetworkProblem.unreachable,
      )
      ..setViewMatches(13, {7});
    await pumpProject(tester, viewId: 13);

    expect(rows(tester), [('Seven', 0)]);
    expect(find.text(en.projectViewNotLoadedTitle), findsNothing);

    data.tasks.setViewMatches(13, {});
    await tester.pumpAndSettle();
    expect(find.text(en.projectViewEmptyTitle), findsOneWidget);
    expect(find.text(en.projectViewEmptyMatchingBody), findsOneWidget);
  });

  testWidgets('a view the device cannot evaluate shows its last download '
      'under a note with its filter', (tester) async {
    data.tasks.setSnapshot(
      'view:13',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.subtract(const Duration(minutes: 3)),
      ),
    );
    await pumpProject(tester);

    await selectView(tester, 'Urgent');

    expect(rows(tester), [('Seven', 0)]);
    expect(
      find.text(en.projectViewFilterNotice('priority >= 4', '3 minutes ago')),
      findsOneWidget,
    );
    // Its filter decides about the done tasks.
    expect(showDoneChip, findsNothing);
  });

  testWidgets('a download that finished after the last tick reads as now', (
    tester,
  ) async {
    data.tasks.setSnapshot(
      'view:13',
      ListSnapshot(
        positions: const {7: 1},
        loadedAt: now.add(const Duration(seconds: 50)),
      ),
    );
    await pumpProject(tester, viewId: 13);

    expect(
      find.text(en.projectViewFilterNotice('priority >= 4', en.relativeNow)),
      findsOneWidget,
    );
  });

  testWidgets('such a view never downloaded says it loads once online', (
    tester,
  ) async {
    data.tasks.refreshProjectListFailure = const NetworkFailure(
      NetworkProblem.unreachable,
    );
    await pumpProject(tester, viewId: 13);

    expect(find.text(en.projectViewNotLoadedTitle), findsOneWidget);
    expect(
      find.text(en.projectViewNotLoadedBody('priority >= 4')),
      findsOneWidget,
    );
    expect(data.tasks.projectListRefreshes, [(1, 13)]);
  });

  testWidgets('a download that got no token is no outage: such a view says '
      'the download failed, not that it loads once online', (tester) async {
    data.tasks.refreshProjectListFailure = const NetworkFailure(
      NetworkProblem.timeout,
      cause: RefreshDeferred.race,
    );
    await pumpProject(tester, viewId: 13);

    expect(find.text(en.projectViewDownloadFailedTitle), findsOneWidget);
    expect(find.text(en.projectViewNotLoadedTitle), findsNothing);
    expect(find.byType(OfflineNotice), findsNothing);
  });

  testWidgets('offline and never downloaded, such a view downloads once '
      'back online', (tester) async {
    data.engine.onRefresh = () async =>
        throw const NetworkFailure(NetworkProblem.unreachable);
    await pumpProject(tester, viewId: 13);
    expect(find.text(en.projectViewNotLoadedTitle), findsOneWidget);

    data.engine.onRefresh = null;
    data.tasks.onRefreshProjectList = (_, _) async => data.tasks.setSnapshot(
      'view:13',
      ListSnapshot(positions: const {7: 1}, loadedAt: now),
    );
    data.engine.emit(SyncIdle(lastSyncedAt: now));
    await tester.pumpAndSettle();

    expect(data.tasks.projectListRefreshes, [(1, 13), (1, 13)]);
    expect(find.text(en.projectViewNotLoadedTitle), findsNothing);
    expect(find.byType(TaskRow), findsOneWidget);
  });

  testWidgets('online, such a view says it is downloading, or that it could '
      'not be downloaded', (tester) async {
    final download = Completer<void>();
    data.tasks.onRefreshProjectList = (_, _) => download.future;
    await pumpProject(tester, viewId: 13);

    expect(find.text(en.projectViewDownloadingTitle), findsOneWidget);
    expect(find.text(en.projectViewNotLoadedTitle), findsNothing);

    data.tasks.refreshProjectListFailure = const NotFound();
    download.complete();
    await tester.pumpAndSettle();
    expect(find.text(en.projectViewDownloadFailedTitle), findsOneWidget);
    expect(
      find.text(en.projectViewDownloadFailedBody('priority >= 4')),
      findsOneWidget,
    );
    expect(find.text(en.projectViewNotLoadedTitle), findsNothing);

    await pullToRefresh(tester, find.byType(CustomScrollView));
    expect(find.byType(DataFailureCard), findsOneWidget);
    expect(find.text(en.projectViewDownloadFailedTitle), findsOneWidget);
  });

  testWidgets('the sort sheet lists the web sorts and keeps the choice per '
      'view', (tester) async {
    await pumpProject(tester);

    await tester.tap(find.byTooltip(en.projectSortCurrent(en.sortManual)));
    await tester.pumpAndSettle();

    final sheet = find.byType(Dialog);
    expect(
      find.descendant(of: sheet, matching: find.byType(ListTile)),
      findsWidgets,
    );
    final first = tester
        .widgetList<ListTile>(
          find.descendant(of: sheet, matching: find.byType(ListTile)),
        )
        .first;
    expect((first.title! as Text).data, en.sortManual);
    expect(first.selected, isTrue);

    await tester.tap(find.text(en.sortTitleAsc));
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.sort, TaskListSort.titleAsc);
    expect(rows(tester).where((row) => row.$2 == 0).map((row) => row.$1), [
      'Eight',
      'Orphan',
      'Parent',
      'Seven',
    ]);
    expect(
      find.byTooltip(en.projectSortCurrent(en.sortTitleAsc)),
      findsOneWidget,
    );

    await selectView(tester, 'Everything');
    expect(
      find.byTooltip(en.projectSortCurrent(en.sortManual)),
      findsOneWidget,
    );
  });

  testWidgets('show done adds a done part below, saved for the view', (
    tester,
  ) async {
    await pumpProject(tester);

    await toggleShowDone(tester);

    expect(data.listPreferences.views['view:11']?.showDone, isTrue);
    expect(sectionTitles(tester), [en.projectTasksDoneSection]);
    // The open child of the done parent moves under it rather than also
    // staying at the top.
    expect(rows(tester).sublist(6), [
      ('Done nine', 0),
      ('Done parent', 0),
      ('Orphan', 1),
    ]);
    expect(find.text('Orphan'), findsOneWidget);
    expect(find.byTooltip(en.taskMarkNotDone), findsNWidgets(3));

    await toggleShowDone(tester);
    expect(sectionTitles(tester), isEmpty);
    expect(find.text('Done nine'), findsNothing);
  });

  testWidgets('favorites first puts the favorite tasks above the others, '
      'saved for the view, and the list then moves by hand no more', (
    tester,
  ) async {
    data.tasks.all = [
      for (final task in tasks())
        if (task.id == 8) task.copyWith(isFavorite: true) else task,
    ];
    await pumpProject(tester);
    final chip = find.widgetWithText(FilterChip, en.projectFavoritesFirstChip);
    expect(rows(tester).first, ('Seven', 0));

    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.favoritesFirst, isTrue);
    expect(rows(tester).where((row) => row.$2 == 0).map((row) => row.$1), [
      'Eight',
      'Seven',
      'Parent',
      'Orphan',
    ]);
    expect(find.byType(ReorderSlot<int>), findsNothing);

    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.favoritesFirst, isFalse);
    expect(rows(tester).first, ('Seven', 0));
    expect(find.byType(ReorderSlot<int>), findsWidgets);
  });

  testWidgets('started only leaves out the tasks whose start date is still '
      'ahead, with their subtasks, saved for the view', (tester) async {
    final tomorrow = now.add(const Duration(days: 1));
    data.tasks.all = [
      for (final task in tasks())
        if (task.id == 8 || task.id == 2)
          task.copyWith(startDate: tomorrow)
        else if (task.id == 7)
          task.copyWith(startDate: now.subtract(const Duration(days: 1)))
        else
          task,
    ];
    await pumpProject(tester);
    final chip = find.widgetWithText(FilterChip, en.projectHideNotStartedChip);
    expect(rows(tester).map((row) => row.$1), contains('Eight'));

    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.hideNotStarted, isTrue);
    expect(rows(tester), [
      ('Seven', 0),
      ('Parent', 0),
      ('Done child', 1),
      ('Orphan', 0),
    ]);

    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(data.listPreferences.views['view:11']?.hideNotStarted, isFalse);
    expect(rows(tester).map((row) => row.$1), contains('Grandchild'));
  });

  testWidgets('a line runs only between a task with its subtasks and the '
      'next, never inside one, also in the done part', (tester) async {
    await pumpProject(tester);
    await selectView(tester, 'Everything');
    Finder rowOf(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(TaskRow));
    final dividers = find.descendant(
      of: find.byType(ProjectListBody),
      matching: find.byType(Divider),
    );
    final lineTops = [
      for (var i = 0; i < dividers.evaluate().length; i++)
        tester.getTopLeft(dividers.at(i)).dy,
    ];
    bool lineAbove(String title) {
      final top = tester.getTopLeft(rowOf(title)).dy;
      return lineTops.where((y) => y < top && y > top - 2).length == 1;
    }

    final all = rows(tester);
    final firstOpen = all.first.$1;
    // A line above each top-level row but the first of the open and of the
    // done part; none above a subtask.
    for (final (title, depth) in all) {
      expect(
        lineAbove(title),
        depth == 0 && title != firstOpen && title != 'Done nine',
        reason: title,
      );
    }
    expect(lineTops, hasLength(all.where((row) => row.$2 == 0).length - 2));
    // From edge to edge of the rows, without a card around them.
    final width = tester.getSize(dividers.first).width;
    expect(tester.getSize(rowOf(firstOpen)).width, width);
    expect(
      tester.widget<Divider>(dividers.first).color,
      Theme.of(tester.element(dividers.first)).colorScheme.outlineVariant,
    );
  });

  testWidgets('a selected row is marked by its own fill, there being no '
      'card', (tester) async {
    await pumpProject(tester);
    await tester.longPress(find.text('Eight'));
    await tester.pumpAndSettle();

    Finder rowOf(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(TaskRow));
    SelectedTaskHighlight highlightOf(String title) =>
        tester.widget<SelectedTaskHighlight>(
          find.descendant(
            of: rowOf(title),
            matching: find.byType(SelectedTaskHighlight),
          ),
        );
    expect(highlightOf('Eight').selected, isTrue);
    expect(highlightOf('Seven').selected, isFalse);
    // The list's own surfaces between the page and a row paint nothing.
    final surfaces = find.descendant(
      of: find.byType(ProjectListBody),
      matching: find.ancestor(
        of: rowOf('Eight'),
        matching: find.byType(Material),
      ),
    );
    expect(surfaces, findsWidgets);
    for (final surface in tester.widgetList<Material>(surfaces)) {
      expect(surface.type, MaterialType.transparency);
    }
  });

  testWidgets('a row that stops being the last keeps its element, so its '
      'state and focus', (tester) async {
    await pumpProject(tester);
    await toggleShowDone(tester);
    Element orphan() => tester.element(
      find.ancestor(of: find.text('Orphan'), matching: find.byType(TaskRow)),
    );
    final before = orphan();

    data.tasks.all = [
      ...tasks(),
      sampleTask(
        id: 10,
        title: 'Done ten',
        done: true,
        doneAt: now.subtract(const Duration(days: 2)),
      ),
    ];
    await tester.pumpAndSettle();

    expect(rows(tester).last, ('Done ten', 0));
    expect(identical(orphan(), before), isTrue);
  });

  testWidgets('only a view that shows done tasks loads them', (tester) async {
    await pumpProject(tester);
    expect(data.tasks.projectListWatches.last, (1, 11, false));

    await toggleShowDone(tester);
    expect(data.tasks.projectListWatches.last, (1, 11, true));

    await selectView(tester, 'Urgent');
    expect(data.tasks.projectListWatches.last, (1, 13, false));
    await selectView(tester, 'Everything');
    expect(data.tasks.projectListWatches.last, (1, 12, true));
  });

  testWidgets('a project without views lists its open tasks and only syncs', (
    tester,
  ) async {
    data.projects.all = [work(views: const [])];
    await pumpProject(tester);

    expect(find.byType(TabBar), findsNothing);
    // No positions without a view: newest first.
    expect(rows(tester).first, ('Eight', 0));
    expect(data.tasks.projectListRefreshes, isEmpty);

    await refreshFromMenu(tester);
    expect(data.tasks.projectListRefreshes, [(1, 0)]);
  });

  testWidgets('empty states differ with and without done tasks', (
    tester,
  ) async {
    data.tasks.all = [sampleTask(id: 1, title: 'Finished', done: true)];
    await pumpProject(tester);
    expect(find.text(en.projectTasksEmptyTitle), findsOneWidget);

    await toggleShowDone(tester);
    expect(find.text('Finished'), findsOneWidget);

    data.tasks.all = [];
    await tester.pumpAndSettle();
    expect(find.text(en.projectTasksEmptyAllTitle), findsOneWidget);
  });

  testWidgets('a project missing from the list still shows its tasks', (
    tester,
  ) async {
    data.tasks.all = [sampleTask(id: 1, title: 'Lonely', projectId: 42)];
    await pumpProject(tester, id: 42);

    expect(find.widgetWithText(AppBar, en.projectUnknownTitle), findsOneWidget);
    expect(find.text('Lonely'), findsOneWidget);
  });

  testWidgets('in German', (tester) async {
    useLocale(tester, const Locale('de'));
    await pumpProject(tester);

    expect(find.widgetWithText(Tab, de.projectViewList), findsOneWidget);
    expect(
      find.widgetWithText(FilterChip, de.projectShowDoneChip),
      findsOneWidget,
    );
    expect(
      find.byTooltip(de.projectSortCurrent(de.sortManual)),
      findsOneWidget,
    );
  });
}
