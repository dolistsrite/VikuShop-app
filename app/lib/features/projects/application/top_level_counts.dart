import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';

/// This fork (#17): a project's "12 open" and its count in the lists of
/// projects leave out the subtasks nested below its tasks, the offers of a
/// shopping list, and count what the list shows at its top level.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides), as they count every task.
final topLevelCountsProvider = Provider<bool>((_) => true);

/// This fork (#17): the open tasks the counts of "Assigned to me" and "All
/// open" in the lists of projects are made of, those a list shows on top;
/// every open task where [topLevelCountsProvider] is off. The lists
/// themselves still use the open tasks of `openTasksProvider`.
final topLevelOpenTasksProvider = StreamProvider<List<Task>>(
  (ref) =>
      ref
          .watch(taskRepositoryProvider)
          ?.watchOpenTasks(topLevelOnly: ref.watch(topLevelCountsProvider)) ??
      const Stream.empty(),
);
