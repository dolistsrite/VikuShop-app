import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'start_screen_settings.g.dart';

final _log = Logger('StartScreen');

const startScreenKey = 'start.screen';

/// Where the app opens once signed in and synced.
enum StartScreen {
  overview,
  upcoming,
  projects,

  /// The project whose tasks were opened last, else the overview.
  lastList,
}

/// The device-wide start screen, the overview unless another was picked.
@Riverpod(keepAlive: true)
class StartScreenChoice extends _$StartScreenChoice {
  @override
  Future<StartScreen> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(startScreenKey);
    return StartScreen.values.asNameMap()[stored] ?? StartScreen.overview;
  }

  Future<void> set(StartScreen screen) async {
    state = AsyncData(screen);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(startScreenKey, screen.name);
    } on Object catch (error) {
      _log.warning('Could not store the start screen: ${error.runtimeType}');
    }
  }
}
