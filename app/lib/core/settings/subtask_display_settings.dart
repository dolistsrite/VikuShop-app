import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'subtask_display_settings.g.dart';

final _log = Logger('SubtaskDisplay');

const subtaskDisplayKey = 'subtasks.display';

/// Where a project's list view shows a task's subtasks.
enum SubtaskDisplay {
  /// Nested under the task in the list, as the web does.
  list,

  /// Only on the task's page: the list shows the top-level tasks, each
  /// with its number of subtasks.
  detail,
}

/// The device-wide place for subtasks, the list unless another was picked.
@Riverpod(keepAlive: true)
class SubtaskDisplayChoice extends _$SubtaskDisplayChoice {
  @override
  Future<SubtaskDisplay> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(subtaskDisplayKey);
    return SubtaskDisplay.values.asNameMap()[stored] ?? SubtaskDisplay.list;
  }

  Future<void> set(SubtaskDisplay display) async {
    state = AsyncData(display);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(subtaskDisplayKey, display.name);
    } on Object catch (error) {
      _log.warning('Could not store the subtask display: ${error.runtimeType}');
    }
  }
}
