import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/core/repositories/list_preferences_providers.dart';
import 'package:vikunja_mobile/core/settings/start_screen_settings.dart';

part 'start_location.g.dart';

/// Where the splash leads once the account is synced and the notification
/// setup is behind it: the start screen picked on this device, for the last
/// list the active account's project opened last, else the overview. Kept
/// alive, so that bootstrap's read before the first frame is the router's.
@Riverpod(keepAlive: true)
Future<String> startLocation(Ref ref) async {
  final screen = await ref.watch(startScreenChoiceProvider.future);
  return switch (screen) {
    StartScreen.overview => AppRoutes.overview,
    StartScreen.upcoming => AppRoutes.upcoming,
    StartScreen.projects => AppRoutes.projects,
    StartScreen.lastList => switch (await _lastProject(ref)) {
      final int projectId => AppRoutes.project(projectId),
      null => AppRoutes.overview,
    },
  };
}

Future<int?> _lastProject(Ref ref) async =>
    await ref.watch(listPreferencesProvider)?.watchLastProject().first;
