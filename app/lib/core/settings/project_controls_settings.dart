import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'project_controls_settings.g.dart';

final _log = Logger('ProjectControls');

// A new key in this fork: the switch is gone, an earlier choice no longer
// counts.
const compactViewControlsKey = 'project.compactcontrols.fork';

/// Whether a project's view controls are compact where nothing was
/// picked on this device yet.
const compactViewControlsByDefault = true;

/// Whether a project's screen shows its views as a "Views" chip at the
/// end of the chips above the tasks instead of as tabs, and the sort chip
/// says "Sort" instead of the current sort. Device-wide.
@Riverpod(keepAlive: true)
class CompactViewControls extends _$CompactViewControls {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(compactViewControlsKey);
    return switch (stored) {
      'true' => true,
      'false' => false,
      _ => compactViewControlsByDefault,
    };
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(compactViewControlsKey, '$enabled');
    } on Object catch (error) {
      _log.warning('Could not store the controls layout: ${error.runtimeType}');
    }
  }
}
