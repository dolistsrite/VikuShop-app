import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'task_detail_layout_settings.g.dart';

final _log = Logger('TaskDetailLayout');

// A new key in this fork: the switch is gone, an earlier choice no longer
// counts.
const fullHeightTaskDetailKey = 'taskdetail.fullheight.fork';

/// Whether a task's details open at full height where nothing was picked
/// on this device yet.
const fullHeightTaskDetailByDefault = true;

/// Whether the sheet with a task's details opens at its full height
/// instead of two thirds of the screen (Android's sheet), and the new task
/// sheet takes the full height with its form at the top, so that neither
/// moves while it is used. Device-wide.
@Riverpod(keepAlive: true)
class FullHeightTaskDetail extends _$FullHeightTaskDetail {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(fullHeightTaskDetailKey);
    return switch (stored) {
      'true' => true,
      'false' => false,
      _ => fullHeightTaskDetailByDefault,
    };
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(fullHeightTaskDetailKey, '$enabled');
    } on Object catch (error) {
      _log.warning('Could not store the detail height: ${error.runtimeType}');
    }
  }
}
