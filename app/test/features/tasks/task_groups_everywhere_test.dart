import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/features/common/presentation/list_section_header.dart';
import 'package:vikunja_mobile/features/common/presentation/search_pill.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_group.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork: the Overview, Upcoming, the smart lists and the search show a
/// task as a group without a card, a line only between groups.
void main() {
  // A Tuesday.
  final now = DateTime(2026, 10, 13, 12);
  late SyncFakes data;

  setUp(() {
    data = SyncFakes(now: now);
    data.projects.all = [sampleProject(id: 1, title: 'Work')];
    data.tasks.all = [
      sampleTask(
        id: 1,
        title: 'Old bill',
        due: DateTime(2026, 10, 11, 10),
        favorite: true,
      ),
      sampleTask(
        id: 2,
        title: 'Old call',
        due: DateTime(2026, 10, 12, 10),
        favorite: true,
      ),
      sampleTask(
        id: 3,
        title: 'Today report',
        due: DateTime(2026, 10, 13, 18),
        favorite: true,
      ),
      sampleTask(
        id: 4,
        title: 'Today plants',
        due: DateTime(2026, 10, 13, 20),
        favorite: true,
      ),
      sampleTask(
        id: 5,
        title: 'Tomorrow trip',
        due: DateTime(2026, 10, 14, 9),
        favorite: true,
      ),
      sampleTask(id: 6, title: 'Someday report', favorite: true),
    ];
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    String? route,
    bool grouped = true,
  }) async {
    usePhoneSurface(tester, logicalSize: const Size(360, 2000));
    await pumpSignedInApp(
      tester,
      sync: data,
      now: now,
      taskGroupsEverywhere: grouped,
    );
    if (route != null) {
      containerOf(tester).read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
    }
  }

  /// Every row is its own group here: a line above each but the first of a
  /// section, none right under a heading, no card around the rows.
  void expectLines(WidgetTester tester, {required int sections}) {
    final rows = find.byType(TaskRow).evaluate().length;
    expect(rows, greaterThan(sections));
    final lines = find.descendant(
      of: find.byType(TaskGroup),
      matching: find.byType(Divider),
    );
    expect(lines.evaluate().length, rows - sections);
    expect(find.byType(SectionCardItem), findsNothing);
    final tops = [
      for (var i = 0; i < lines.evaluate().length; i++)
        tester.getTopLeft(lines.at(i)).dy,
    ];
    for (final header in find.byType(ListSectionHeader).evaluate()) {
      final bottom = tester.getBottomLeft(find.byWidget(header.widget)).dy;
      expect(tops.where((y) => y >= bottom && y < bottom + 2), isEmpty);
    }
    // 1 dp outlineVariant, across the rows.
    final line = tester.widget<Divider>(lines.first);
    expect(line.thickness, 1);
    expect(
      line.color,
      Theme.of(tester.element(lines.first)).colorScheme.outlineVariant,
    );
  }

  testWidgets('the Overview: a line between the tasks of a section', (
    tester,
  ) async {
    await pumpPage(tester);
    // Overdue 2, Today 2, Next 7 days 1, No due date 1.
    expectLines(tester, sections: 4);
  });

  testWidgets('Upcoming: a line between the tasks of a day and of Overdue', (
    tester,
  ) async {
    await pumpPage(tester, route: AppRoutes.upcoming);
    // Overdue 2, Today 2, Tomorrow 1; the undated task is not in it.
    expectLines(tester, sections: 3);
  });

  testWidgets('a smart list: a line between its tasks', (tester) async {
    await pumpPage(tester, route: AppRoutes.project(Project.favoritesId));
    expectLines(tester, sections: 4);
  });

  testWidgets('the search: a line between the found tasks', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byType(SearchPill));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'report');
    await tester.pumpAndSettle();
    expect(find.byType(TaskRow), findsNWidgets(2));
    expectLines(tester, sections: 1);
  });

  testWidgets('without the fork switch the cards stay', (tester) async {
    await pumpPage(tester, grouped: false);
    expect(find.byType(TaskGroup), findsNothing);
    expect(find.byType(SectionCardItem), findsWidgets);
  });
}
