import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart' show maxSubtaskDepth;
import 'package:vikunja_mobile/core/db/daos/tasks_dao.dart' show OpenArticle;
import 'package:vikunja_mobile/features/overview/application/due_date_groups.dart';
import 'package:vikunja_mobile/features/projects/application/project_list_model.dart'
    show ProjectListRow;
import 'package:vikunja_mobile/features/tasks/application/task_validity.dart';

/// This fork: what "All open" and "Assigned to me" show, and what their
/// counts in the list of projects count: one source, so they cannot differ.
///
/// An article is shown while its main task has started (when [validToday])
/// and, with a [person], while the main task or one of its shown open
/// subtasks is assigned to that person. Of its subtasks, only those that
/// have started (when [validToday]) are shown.
List<OpenArticle> shownArticles(
  List<OpenArticle> articles, {
  required DateTime now,
  bool validToday = true,
  int? person,
}) {
  bool started(Task task) => !validToday || !startsAfter(task, now);
  bool assigned(Task task) => task.assignees.any((user) => user.id == person);
  return [
    for (final article in articles)
      if (started(article.task))
        if (_shownBelow(article, started) case final below
            when person == null ||
                assigned(article.task) ||
                below.any(assigned))
          (task: article.task, openBelow: below),
  ];
}

List<Task> _shownBelow(OpenArticle article, bool Function(Task) started) => [
  for (final task in article.openBelow)
    if (started(task)) task,
];

/// This fork: how many articles the list of projects counts for "All open"
/// ([person] null) or "Assigned to me": the shown ones when [byStart] (the
/// lists' default chip), else every open task, as before.
int articleCount(
  List<OpenArticle> articles, {
  required DateTime now,
  required bool byStart,
  int? person,
}) => byStart
    ? shownArticles(articles, now: now, person: person).length
    : person == null
    ? articles.length
    : shownArticles(
        articles,
        now: now,
        validToday: false,
        person: person,
      ).length;

/// The articles' main tasks in the sections of [now]'s due dates. An
/// article sorts by its main task's due date, else by the earliest due date
/// of its open subtasks: the offers of a shopping list carry the dates
/// (when an offer ends), the main task usually none.
List<DueSection> groupArticlesByDueDate(
  List<Task> mainTasks,
  Map<int, List<Task>> belowById,
  DateTime now, {
  bool dayBased = false,
}) {
  DateTime? dueOf(Task main) {
    if (main.dueDate != null) return main.dueDate;
    final dates = [
      for (final task in belowById[main.id] ?? const <Task>[]) ?task.dueDate,
    ]..sort();
    return dates.firstOrNull;
  }

  final byId = {for (final task in mainTasks) task.id: task};
  return [
    for (final section in groupTasksByDueDate(
      [
        for (final main in mainTasks)
          if (dueOf(main) case final due? when main.dueDate == null)
            main.copyWith(dueDate: due)
          else
            main,
      ],
      now,
      dayBased: dayBased,
    ))
      DueSection(section.group, [
        for (final task in section.tasks) byId[task.id]!,
      ]),
  ];
}

/// The rows of one article as the project's list shows them: the main task,
/// then its open subtasks nested below, in the order the main task lists
/// them; [folded] tasks hide theirs.
List<ProjectListRow> articleRows(
  OpenArticle article, {
  Set<int> folded = const {},
}) {
  // The open tasks below are found by their parents: the main task's own
  // subtasks may not be loaded with it.
  // One whose parent is done, so not in the article, hangs under the main
  // task.
  final known = {article.task.id, for (final t in article.openBelow) t.id};
  final children = <int, List<Task>>{};
  for (final task in article.openBelow) {
    final parents = [
      for (final parent in task.parentTasks)
        if (known.contains(parent.id)) parent.id,
    ];
    for (final id in parents.isEmpty ? [article.task.id] : parents) {
      children.putIfAbsent(id, () => []).add(task);
    }
  }
  final rows = <ProjectListRow>[];
  void add(Task task, int depth, Task? parent, Set<int> path) {
    final below = depth < maxSubtaskDepth
        ? [
            for (final child in children[task.id] ?? const <Task>[])
              if (!path.contains(child.id)) child,
          ]
        : const <Task>[];
    final isFolded = below.isNotEmpty && folded.contains(task.id);
    rows.add(
      ProjectListRow(
        task,
        depth,
        parent: parent,
        subtaskCount: below.length,
        folded: isFolded,
      ),
    );
    for (final child in below) {
      if (!isFolded) add(child, depth + 1, task, {...path, child.id});
    }
  }

  add(article.task, 0, null, {article.task.id});
  return rows;
}
