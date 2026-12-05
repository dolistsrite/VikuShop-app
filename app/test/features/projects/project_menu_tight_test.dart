import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/projects/application/project_access.dart';
import 'package:vikunja_mobile/features/projects/presentation/manage/project_more_page.dart';
import 'package:vikunja_mobile/features/projects/presentation/project_tasks_screen.dart';
import 'package:vikunja_mobile/features/projects/presentation/projects_screen.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: the list menu in its short form, with the "More" page.
void main() {
  final now = DateTime(2026, 10, 10, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [
      sampleProject(id: 1, title: 'Work', position: 1),
      sampleProject(id: 2, title: 'Home', position: 2),
      sampleProject(id: 5, title: 'Old', archived: true, position: 3),
    ];
    data.tasks.all = [sampleTask(id: 1, title: 'Plan')];
  });

  Future<void> pumpProject(WidgetTester tester, int id) async {
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      projectMenuTight: true,
      completeExpired: true,
    );
    containerOf(tester).read(appRouterProvider).go(AppRoutes.project(id));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(en.moreActions));
    await tester.pumpAndSettle();
  }

  List<String> shownInOrder(WidgetTester tester, List<String> labels) =>
      [
        for (final label in labels)
          if (find.text(label).evaluate().isNotEmpty) label,
      ]..sort(
        (a, b) => tester
            .getTopLeft(find.text(a))
            .dy
            .compareTo(tester.getTopLeft(find.text(b)).dy),
      );

  final more = [
    en.projectViewsManage,
    en.projectNewSubproject,
    en.projectDuplicate,
    en.projectArchive,
    en.projectDelete,
  ];

  testWidgets('the menu has the short list in order, ending in More', (
    tester,
  ) async {
    await pumpProject(tester, 1);

    expect(
      shownInOrder(tester, [
        en.refresh,
        en.projectEdit,
        en.shareMenuItem,
        en.selectTasks,
        en.projectCompleteExpired,
        en.projectAddToFavourites,
        en.followProject,
        en.projectMoreItemFork,
        ...more,
      ]),
      [
        en.projectEdit,
        en.shareMenuItem,
        en.selectTasks,
        en.projectCompleteExpired,
        en.projectAddToFavourites,
        en.followProject,
        en.projectMoreItemFork,
      ],
    );
    expect(find.text(en.refresh), findsNothing);
  });

  testWidgets('More opens a page of its own with the rest, Delete last', (
    tester,
  ) async {
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();

    expect(find.byType(ProjectMorePage), findsOneWidget);
    expect(find.text(en.projectMoreTitleFork('Work')), findsOneWidget);
    expect(shownInOrder(tester, more), more);
  });

  testWidgets('Delete from the page asks, deletes and leaves', (tester) async {
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectDelete));
    await tester.pumpAndSettle();
    expect(find.text(en.projectDeleteTitle('Work')), findsOneWidget);
    await tester.tap(find.text(en.projectDelete).last);
    await tester.pumpAndSettle();

    expect(data.projects.deletes, [1]);
    expect(find.byType(ProjectMorePage), findsNothing);
    expect(find.byType(ProjectTasksScreen), findsNothing);
    expect(find.byType(ProjectsScreen), findsOneWidget);
  });

  testWidgets('an archived project offers More with Unarchive alone', (
    tester,
  ) async {
    await pumpProject(tester, 5);
    expect(find.text(en.projectEdit), findsNothing);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();

    expect(find.text(en.projectUnarchive), findsOneWidget);
    expect(find.text(en.projectDelete), findsNothing);
  });

  testWidgets('Archive and Unarchive from the page go back to the list', (
    tester,
  ) async {
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectArchive));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectArchive).last);
    await tester.pumpAndSettle();

    expect(data.projects.byId(1)!.isArchived, isTrue);
    expect(find.byType(ProjectMorePage), findsNothing);
    expect(find.byType(ProjectTasksScreen), findsOneWidget);
    expect(find.text(en.projectArchivedNote), findsOneWidget);

    await tester.tap(find.byTooltip(en.moreActions));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectUnarchive));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectUnarchive).last);
    await tester.pumpAndSettle();

    expect(data.projects.byId(1)!.isArchived, isFalse);
    expect(find.byType(ProjectMorePage), findsNothing);
    expect(find.byType(ProjectTasksScreen), findsOneWidget);
  });

  testWidgets('Duplicate from the page leaves it, and Back from the copy '
      'is not the page', (tester) async {
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectDuplicate));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectDuplicate).last);
    await tester.pumpAndSettle();

    expect(find.byType(ProjectMorePage), findsNothing);
    expect(find.widgetWithText(AppBar, 'Work - duplicate'), findsOneWidget);
    // As with the menu before: the copy replaces the stack, and Back leaves
    // for the Projects tab, never for the page.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectMorePage), findsNothing);
    expect(find.byType(ProjectsScreen), findsOneWidget);
  });

  testWidgets('a very long list name stays on one line in the title, and '
      'Delete has a card of its own', (tester) async {
    data.projects.all = [
      sampleProject(id: 1, title: 'Very long name ' * 12, position: 1),
    ];
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.textContaining('Very long name'),
    );
    expect(tester.getSize(title).height, lessThan(30));
    final delete = tester.getTopLeft(find.text(en.projectDelete)).dy;
    final archive = tester.getBottomLeft(find.text(en.projectArchive)).dy;
    expect(delete - archive, greaterThan(40));
  });

  testWidgets('cancelling Archive keeps the page', (tester) async {
    await pumpProject(tester, 1);
    await tester.tap(find.text(en.projectMoreItemFork));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.projectArchive));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.cancel));
    await tester.pumpAndSettle();

    expect(find.byType(ProjectMorePage), findsOneWidget);
  });

  testWidgets('the default project offers no Delete on the page', (
    tester,
  ) async {
    await pumpProject(tester, 1);
    // Sanity: this project is not the default, so Delete shows above; the
    // rule itself is in projectMoreEntries.
    expect(
      projectMoreEntries(
        access: const ProjectAccess(Permission.admin),
        guest: false,
        archived: false,
        isDefault: true,
      ).delete,
      isFalse,
    );
    expect(
      projectMoreEntries(
        access: const ProjectAccess(Permission.admin),
        guest: true,
        archived: false,
        isDefault: false,
      ).any,
      isFalse,
    );
  });
}
