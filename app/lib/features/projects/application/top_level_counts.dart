import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/core/db/daos/tasks_dao.dart' show OpenArticle;
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';

export 'package:vikunja_mobile/core/db/daos/tasks_dao.dart' show OpenArticle;

/// This fork (#17): a project's "12 open" and its count in the lists of
/// projects count articles: the tasks the list shows at its top level that
/// are open or have an open subtask (the offers of a shopping list); the
/// subtasks themselves never count.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides), as they count every task.
final topLevelCountsProvider = Provider<bool>((_) => true);

/// This fork: the tasks the counts of "Assigned to me" and "All open" in
/// the lists of projects are made of, the articles: each task on top of its
/// project that is open itself or has an open subtask below it counts once,
/// with those open subtasks; the subtasks never count extra. Every open
/// task, each alone, where [topLevelCountsProvider] is off.
final topLevelOpenTasksProvider = StreamProvider<List<OpenArticle>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  if (repository == null) return const Stream.empty();
  if (ref.watch(topLevelCountsProvider)) return repository.watchOpenArticles();
  return repository.watchOpenTasks().map(
    (tasks) => [for (final task in tasks) (task: task, openBelow: <Task>[])],
  );
});
