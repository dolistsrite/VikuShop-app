import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/app/vikunja_app.dart';
import 'package:vikunja_mobile/app/widgets/chips_wrap.dart';
import 'package:vikunja_mobile/core/links/external_link_opener.dart';
import 'package:vikunja_mobile/core/network/network_providers.dart';
import 'package:vikunja_mobile/core/repositories/subtask_labels_with_task.dart';
import 'package:vikunja_mobile/core/settings/auto_end_date_settings.dart';
import 'package:vikunja_mobile/core/settings/date_only_settings.dart';
import 'package:vikunja_mobile/core/settings/label_everywhere.dart';
import 'package:vikunja_mobile/core/settings/new_task_form_always.dart';
import 'package:vikunja_mobile/core/settings/new_task_layout_settings.dart';
import 'package:vikunja_mobile/core/settings/plain_new_label.dart';
import 'package:vikunja_mobile/core/settings/project_controls_settings.dart';
import 'package:vikunja_mobile/core/settings/quick_add_start_date.dart';
import 'package:vikunja_mobile/core/settings/reminders_hidden.dart';
import 'package:vikunja_mobile/core/settings/repeats_hidden.dart';
import 'package:vikunja_mobile/core/settings/task_detail_layout_settings.dart';
import 'package:vikunja_mobile/core/time/clock_provider.dart';
import 'package:vikunja_mobile/features/home/application/app_version.dart';
import 'package:vikunja_mobile/features/onboarding/application/current_server.dart';
import 'package:vikunja_mobile/features/projects/application/complete_expired.dart';
import 'package:vikunja_mobile/features/projects/application/project_menu_tight.dart';
import 'package:vikunja_mobile/features/projects/application/top_level_counts.dart';
import 'package:vikunja_mobile/features/search/application/search_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_group.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';
import 'package:vikunja_mobile/features/upcoming/application/upcoming_count_all_shown.dart';

import 'auth_fakes.dart';
import 'fakes.dart';
import 'notification_ui_fakes.dart';
import 'server_connections.dart';
import 'sync_fakes.dart';

final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
final AppLocalizations de = lookupAppLocalizations(const Locale('de'));

const phoneSize = Size(360, 740);

void usePhoneSurface(WidgetTester tester, {Size logicalSize = phoneSize}) {
  tester.view
    ..devicePixelRatio = 3
    ..physicalSize = logicalSize * 3;
  addTearDown(tester.view.reset);
}

void useLocale(WidgetTester tester, Locale locale) {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

/// The device's 24-hour switch on, as a German device has it unless the
/// user turned it off; tests run with it off.
void useDevice24HourClock(WidgetTester tester) {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
}

void useAccessibilityExtremes(WidgetTester tester) {
  tester.platformDispatcher
    ..textScaleFactorTestValue = 2
    ..platformBrightnessTestValue = Brightness.dark;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// The version the Account tab shows; the real one comes with the client
/// identity, which would also give the screens a real HTTP client.
const AppVersion testAppVersion = (version: '1.0.0', build: '42');

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VikunjaApp)));

/// Everything below the screens is faked; no network, no database and no
/// notification plugin.
List<Override> appOverrides({
  FakeServerConnector? connector,
  FakeExternalLinkOpener? linkOpener,
  AuthFakes? auth,
  SyncFakes? sync,
  NotificationFakes? notifications,
  bool searchShowsDone = true,
  bool autoEndOnSunday = false,
  bool dateOnly = false,
  bool compactNewTask = false,
  bool fullHeightTaskDetail = false,
  bool compactViewControls = false,
  bool sheetsAsPages = false,
  bool chipsWrap = false,
  bool topLevelCounts = false,
  bool subtaskLabelsWithTask = false,
  bool upcomingCountAllShown = false,
  bool completeExpired = false,
  bool projectMenuTight = false,
  bool remindersHidden = false,
  bool repeatsHidden = false,
  bool newTaskFormAlways = false,
  bool plainNewLabel = false,
  bool labelEverywhere = false,
  bool quickAddStartDate = false,
  bool priorityChevrons = false,
  bool taskGroupsEverywhere = false,
}) => [
  appVersionProvider.overrideWithValue(testAppVersion),
  serverConnectorProvider.overrideWithValue(connector ?? FakeServerConnector()),
  externalLinkOpenerProvider.overrideWithValue(
    linkOpener ?? FakeExternalLinkOpener(),
  ),
  // This fork hides done tasks in the search; upstream tests expect them.
  searchShowsDoneByDefaultProvider.overrideWithValue(searchShowsDone),
  // This fork ends a new start on a Sunday; upstream tests set the start
  // alone.
  autoEndOnSundayInEffectProvider.overrideWithValue(autoEndOnSunday),
  // This fork asks for and shows task dates without a time; upstream's
  // tests pick and read times.
  dateOnlyInEffectProvider.overrideWithValue(dateOnly),
  // This fork's new task sheet is compact; the upstream tests are about
  // its rows of chips.
  compactNewTaskProvider.overrideWithValue(compactNewTask),
  // Its task details open at full height; the upstream tests are about
  // the sheet's first height of two thirds.
  fullHeightTaskDetailProvider.overrideWithValue(fullHeightTaskDetail),
  // And its list controls are compact; the upstream tests are about the
  // tabs and the chips.
  compactViewControlsProvider.overrideWithValue(compactViewControls),
  // This fork opens sheets as pages; the upstream tests are about the
  // sheets.
  sheetsAsPagesProvider.overrideWithValue(sheetsAsPages),
  // This fork's chips of a field wrap; the upstream tests are about one
  // line that scrolls.
  chipsWrapProvider.overrideWithValue(chipsWrap),
  topLevelCountsProvider.overrideWithValue(topLevelCounts),
  subtaskLabelsWithTaskProvider.overrideWithValue(subtaskLabelsWithTask),
  upcomingCountAllShownProvider.overrideWithValue(upcomingCountAllShown),
  completeExpiredProvider.overrideWithValue(completeExpired),
  // This fork's list menu has a "More" page; the upstream tests are about
  // the one long menu.
  projectMenuTightProvider.overrideWithValue(projectMenuTight),
  // This fork shows no reminders; the upstream tests are about them.
  remindersHiddenProvider.overrideWithValue(remindersHidden),
  // This fork offers no repeats; the upstream tests are about them.
  repeatsHiddenProvider.overrideWithValue(repeatsHidden),
  // This fork's form shows the description and labels at once.
  newTaskFormAlwaysProvider.overrideWithValue(newTaskFormAlways),
  // This fork shows a label to create like any other.
  plainNewLabelProvider.overrideWithValue(plainNewLabel),
  // This fork's label search also finds the label "Everywhere".
  labelEverywhereProvider.overrideWithValue(labelEverywhere),
  // This fork's quick add reads a date alone as the start date.
  quickAddStartDateProvider.overrideWithValue(quickAddStartDate),
  // This fork draws a priority as chevrons without its name.
  priorityChevronsProvider.overrideWithValue(priorityChevrons),
  // This fork shows tasks on its other pages as groups without cards; the
  // upstream tests are about the cards.
  taskGroupsEverywhereProvider.overrideWithValue(taskGroupsEverywhere),
  ...(auth ?? AuthFakes()).overrides,
  ...(sync ?? SyncFakes()).overrides,
  ...(notifications ?? NotificationFakes()).overrides,
];

/// With [settle] false the first screen is only pumped a few frames: for a
/// screen with an indeterminate progress indicator, which never settles.
Future<void> pumpVikunjaApp(
  WidgetTester tester, {
  FakeServerConnector? connector,
  FakeExternalLinkOpener? linkOpener,
  AuthFakes? auth,
  SyncFakes? sync,
  NotificationFakes? notifications,
  List<Override> overrides = const [],
  bool commentsBehindRow = false,
  bool firstReactionButtonHidden = false,
  bool simpleDetailPage = false,
  bool oneSubtaskLevel = false,
  bool settle = true,
  bool searchShowsDone = true,
  bool autoEndOnSunday = false,
  bool dateOnly = false,
  bool compactNewTask = false,
  bool fullHeightTaskDetail = false,
  bool compactViewControls = false,
  bool sheetsAsPages = false,
  bool chipsWrap = false,
  bool topLevelCounts = false,
  bool subtaskLabelsWithTask = false,
  bool upcomingCountAllShown = false,
  bool completeExpired = false,
  bool projectMenuTight = false,
  bool remindersHidden = false,
  bool repeatsHidden = false,
  bool newTaskFormAlways = false,
  bool plainNewLabel = false,
  bool labelEverywhere = false,
  bool quickAddStartDate = false,
  bool priorityChevrons = false,
  bool taskGroupsEverywhere = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...appOverrides(
          connector: connector,
          linkOpener: linkOpener,
          auth: auth,
          sync: sync,
          notifications: notifications,
          searchShowsDone: searchShowsDone,
          autoEndOnSunday: autoEndOnSunday,
          dateOnly: dateOnly,
          compactNewTask: compactNewTask,
          fullHeightTaskDetail: fullHeightTaskDetail,
          compactViewControls: compactViewControls,
          sheetsAsPages: sheetsAsPages,
          chipsWrap: chipsWrap,
          topLevelCounts: topLevelCounts,
          subtaskLabelsWithTask: subtaskLabelsWithTask,
          upcomingCountAllShown: upcomingCountAllShown,
          completeExpired: completeExpired,
          projectMenuTight: projectMenuTight,
          remindersHidden: remindersHidden,
          repeatsHidden: repeatsHidden,
          newTaskFormAlways: newTaskFormAlways,
          plainNewLabel: plainNewLabel,
          labelEverywhere: labelEverywhere,
          quickAddStartDate: quickAddStartDate,
          priorityChevrons: priorityChevrons,
          taskGroupsEverywhere: taskGroupsEverywhere,
        ),
        // This fork's comments wait behind a row; the upstream tests are
        // about the comments themselves.
        commentsBehindRowProvider.overrideWithValue(commentsBehindRow),
        // This fork offers no button for a task's first reaction; the
        // upstream tests are about it.
        firstReactionButtonHiddenProvider.overrideWithValue(
          firstReactionButtonHidden,
        ),
        // This fork's task page has a simple header; the upstream tests
        // are about the row of actions.
        simpleDetailPageProvider.overrideWithValue(simpleDetailPage),
        // This fork's subtasks go one level deep; the upstream tests add
        // them to subtasks too.
        oneSubtaskLevelProvider.overrideWithValue(oneSubtaskLevel),
        ...overrides,
      ],
      child: const VikunjaApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await pumpFrames(tester, 3);
  }
}

Future<void> pumpFrames(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps until [finder] matches; for screens that never settle.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  throw TestFailure('Nothing matched $finder within 10 s');
}

Future<void> pumpServerOverview(
  WidgetTester tester,
  ServerConnection connection, {
  FakeExternalLinkOpener? linkOpener,
  AuthFakes? auth,
}) async {
  await pumpVikunjaApp(tester, linkOpener: linkOpener, auth: auth);
  final container = containerOf(tester);
  container.read(currentServerProvider.notifier).select(connection);
  container.read(appRouterProvider).go(AppRoutes.serverOverview);
  await tester.pumpAndSettle();
}

/// Switches to the tab whose bar label is [label], e.g. `en.tabAccount`.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Starts the app signed in to [connection] (a 2.7 server by default)
/// whose data [sync] holds; the account counts as synced just now unless
/// [sync] says otherwise.
Future<AuthFakes> pumpSignedInApp(
  WidgetTester tester, {
  SyncFakes? sync,
  AuthFakes? auth,
  NotificationFakes? notifications,
  DateTime? now,
  ServerConnection? connection,
  List<Override> overrides = const [],
  bool settle = true,
  bool simpleDetailPage = false,
  bool oneSubtaskLevel = false,
  bool searchShowsDone = true,
  bool autoEndOnSunday = false,
  bool dateOnly = false,
  bool compactNewTask = false,
  bool fullHeightTaskDetail = false,
  bool compactViewControls = false,
  bool sheetsAsPages = false,
  bool chipsWrap = false,
  bool topLevelCounts = false,
  bool subtaskLabelsWithTask = false,
  bool upcomingCountAllShown = false,
  bool completeExpired = false,
  bool projectMenuTight = false,
  bool remindersHidden = false,
  bool repeatsHidden = false,
  bool newTaskFormAlways = false,
  bool plainNewLabel = false,
  bool labelEverywhere = false,
  bool quickAddStartDate = false,
  bool priorityChevrons = false,
  bool taskGroupsEverywhere = false,
}) async {
  final fakes = auth ?? AuthFakes();
  await fakes.seedAccount(
    connection ?? fullServer270(),
    tokens: issueTokens(issuedAt: DateTime.now().toUtc()),
  );
  await pumpVikunjaApp(
    tester,
    auth: fakes,
    sync: sync ?? SyncFakes(now: now),
    notifications: notifications,
    overrides: [
      if (now != null) clockProvider.overrideWithValue(() => now),
      ...overrides,
    ],
    settle: settle,
    simpleDetailPage: simpleDetailPage,
    oneSubtaskLevel: oneSubtaskLevel,
    searchShowsDone: searchShowsDone,
    autoEndOnSunday: autoEndOnSunday,
    dateOnly: dateOnly,
    compactNewTask: compactNewTask,
    fullHeightTaskDetail: fullHeightTaskDetail,
    compactViewControls: compactViewControls,
    sheetsAsPages: sheetsAsPages,
    chipsWrap: chipsWrap,
    topLevelCounts: topLevelCounts,
    subtaskLabelsWithTask: subtaskLabelsWithTask,
    upcomingCountAllShown: upcomingCountAllShown,
    completeExpired: completeExpired,
    projectMenuTight: projectMenuTight,
    remindersHidden: remindersHidden,
    repeatsHidden: repeatsHidden,
    newTaskFormAlways: newTaskFormAlways,
    plainNewLabel: plainNewLabel,
    labelEverywhere: labelEverywhere,
    quickAddStartDate: quickAddStartDate,
    priorityChevrons: priorityChevrons,
    taskGroupsEverywhere: taskGroupsEverywhere,
  );
  return fakes;
}

/// Pulls down on [scrollable] far enough to trigger the refresh indicator.
Future<void> pullToRefresh(WidgetTester tester, Finder scrollable) async {
  // The indicator triggers at a quarter of the viewport height.
  final extent = tester.getSize(scrollable).height;
  await tester.fling(scrollable, Offset(0, extent * 0.5), 1000);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}
