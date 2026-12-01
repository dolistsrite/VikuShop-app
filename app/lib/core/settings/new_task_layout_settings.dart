import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'new_task_layout_settings.g.dart';

final _log = Logger('NewTaskLayout');

// A new key in this fork: the switch is gone, an earlier choice no longer
// counts.
const compactNewTaskKey = 'newtask.compact.fork';

/// Whether the new task sheet is compact where nothing was picked on this
/// device yet.
const compactNewTaskByDefault = true;

/// Whether the new task sheet puts the start date, the due date and the
/// priority side by side, each a button that opens its choices, instead
/// of a row of chips for the due date and one for the priority.
/// Device-wide.
@Riverpod(keepAlive: true)
class CompactNewTask extends _$CompactNewTask {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(compactNewTaskKey);
    return switch (stored) {
      'true' => true,
      'false' => false,
      _ => compactNewTaskByDefault,
    };
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(compactNewTaskKey, '$enabled');
    } on Object catch (error) {
      _log.warning('Could not store the sheet layout: ${error.runtimeType}');
    }
  }
}
