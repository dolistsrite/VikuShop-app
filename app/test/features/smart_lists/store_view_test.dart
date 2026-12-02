import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_data.dart';
import '../../helpers/sync_fakes.dart';

/// This fork's shop view: a label's or every list's open tasks, kept to
/// what is valid today and, on a chip, to one person.
void main() {
  final now = DateTime(2026, 12, 1, 10);
  late SyncFakes data;
  const me = User(id: 7, username: 'me', name: 'Me');
  const anna = User(id: 9, username: 'anna', name: 'Anna');

  setUp(() {
    data = SyncFakes(now: now)
      ..tasks.all = [
        sampleTask(id: 1, title: 'Butter', assignees: [me]),
        sampleTask(id: 2, title: 'Milk', assignees: [anna]),
        sampleTask(
          id: 3,
          title: 'Offer from Thursday',
          start: DateTime(2026, 12, 3),
        ),
      ];
  });

  Future<void> open(WidgetTester tester, String route) async {
    usePhoneSurface(tester, logicalSize: const Size(400, 1600));
    await pumpSignedInApp(tester, sync: data, now: now);
    containerOf(tester).read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
  }

  testWidgets('All open leaves out what starts later until Valid today is '
      'off, and a person chip keeps to their tasks', (tester) async {
    await open(tester, AppRoutes.allOpen);

    expect(find.text('Butter'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Offer from Thursday'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-valid-today')));
    await tester.pumpAndSettle();
    expect(find.text('Offer from Thursday'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey(('filter-person', 9))));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Butter'), findsNothing);
  });

  testWidgets('Assigned to me starts on the user', (tester) async {
    await open(tester, AppRoutes.assignedToMe);

    expect(find.text('Butter'), findsOneWidget);
    expect(find.text('Milk'), findsNothing);
  });

  testWidgets('Assigned to me follows the signed-in user until a chip is '
      'changed; off, it shows everyone', (tester) async {
    await open(tester, AppRoutes.assignedToMe);

    await tester.tap(find.byKey(const ValueKey(('filter-person', 7))));
    await tester.pumpAndSettle();
    expect(find.text('Butter'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
  });
}
