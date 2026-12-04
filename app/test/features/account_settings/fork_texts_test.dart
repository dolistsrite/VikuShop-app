import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/repositories/account_settings_repository.dart';
import 'package:vikunja_mobile/features/account_settings/presentation/account_settings_page.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/server_connections.dart';
import '../../helpers/sync_fakes.dart';

// This fork (#106): the account settings say nothing of reminders where
// the app has none, and show the date format's example as the task dates
// are, without a time.
void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    required bool fork,
    DateDisplay? display,
  }) async {
    final auth = AuthFakes();
    final data = SyncFakes();
    usePhoneSurface(tester, logicalSize: const Size(360, 3000));
    data.shared.accountSettings.state = AccountSettingsState(
      settings: UserSettings(dateDisplay: display),
    );
    await auth.seedAccount(
      fullServer270(),
      tokens: issueTokens(issuedAt: DateTime.now().toUtc()),
    );
    await pumpVikunjaApp(
      tester,
      auth: auth,
      sync: data,
      remindersHidden: fork,
      dateOnly: fork,
    );
    unawaited(
      containerOf(tester)
          .read(appRouterProvider)
          .push(AppRoutes.accountSettings),
    );
    await tester.pumpAndSettle();
  }

  Finder inPage(Finder finder) =>
      find.descendant(of: find.byType(AccountSettingsPage), matching: finder);

  testWidgets('the time zone help has no reminders in the fork', (
    tester,
  ) async {
    await pumpPage(tester, fork: true);

    expect(
      inPage(find.text(en.accountSettingsTimezoneHelpNoReminders)),
      findsOneWidget,
    );
    expect(inPage(find.text(en.accountSettingsTimezoneHelp)), findsNothing);
  });

  testWidgets('the time zone help is as upstream with the switches off', (
    tester,
  ) async {
    await pumpPage(tester, fork: false);

    expect(inPage(find.text(en.accountSettingsTimezoneHelp)), findsOneWidget);
  });

  testWidgets('the date format example has no time where dates have none', (
    tester,
  ) async {
    await pumpPage(
      tester,
      fork: true,
      display: DateDisplay.dayMonthYearSlashed,
    );

    final example = tester
        .widgetList<Text>(inPage(find.byType(Text)))
        .where((text) => (text.data ?? '').startsWith('Example:'));
    expect(example, isNotEmpty);
    for (final text in example) {
      expect(text.data, isNot(matches(RegExp(r'\d{1,2}:\d{2}'))));
    }
  });

  testWidgets('the date format example keeps its time with the switch off', (
    tester,
  ) async {
    await pumpPage(
      tester,
      fork: false,
      display: DateDisplay.dayMonthYearSlashed,
    );

    expect(
      inPage(find.textContaining(RegExp(r'Example: .*\d:\d{2}'))),
      findsOneWidget,
    );
  });
}
