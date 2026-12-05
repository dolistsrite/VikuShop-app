import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/main_action.dart';
import 'package:vikunja_mobile/app/layout/readable_width.dart';
import 'package:vikunja_mobile/core/text/project_titles.dart';
import 'package:vikunja_mobile/features/common/presentation/centered_scroll_view.dart';
import 'package:vikunja_mobile/features/common/presentation/refreshable_list.dart';
import 'package:vikunja_mobile/features/overview/application/due_date_groups.dart';
import 'package:vikunja_mobile/features/projects/application/project_list_model.dart'
    show ProjectListRow;
import 'package:vikunja_mobile/features/projects/application/project_tree.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_detail_pane.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_group.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row.dart';

/// A list that is no project, grouped by due date like the Overview, each
/// row with its project, and [doneTasks] in a Done section below, with
/// [doneNote] under it; [emptyState] without tasks. The Overdue heading
/// offers Reschedule ([onReschedule]) while the list does not select.
class DueSectionsList extends ConsumerWidget {
  const new({
    required this.sections,
    required this.projectsById,
    required this.pendingIds,
    required this.now,
    required this.minimumPriority,
    required this.header,
    required this.emptyState,
    required this.onDoneChanged,
    required this.onFavoriteChanged,
    this.onDueDate,
    this.onSelect,
    this.selection,
    this.onReschedule,
    this.changeable,
    this.doneTasks = const [],
    this.doneNote,
    this.articleRows = const {},
    this.onFoldedChanged,
    super.key,
  });

  final List<DueSection> sections;
  final List<Task> doneTasks;
  final String? doneNote;

  /// This fork: for an article's main task by id, its rows as the project's
  /// list shows them (the main task first, its open subtasks nested below);
  /// a task without an entry is a row of its own. [onFoldedChanged] folds
  /// the subtasks of a row away and shows them again.
  final Map<int, List<ProjectListRow>> articleRows;
  final void Function(Task task, {required bool folded})? onFoldedChanged;
  final Map<int, Project> projectsById;
  final Set<int> pendingIds;
  final DateTime now;
  final int minimumPriority;
  final Widget? header;
  final Widget emptyState;
  final void Function(Task task, {required bool done}) onDoneChanged;
  final void Function(Task task, {required bool favorite}) onFavoriteChanged;
  final void Function(Task task)? onDueDate;
  final void Function(Task task)? onSelect;

  /// Each row's selection while the list selects; null otherwise.
  final TaskRowSelection? Function(Task task)? selection;

  /// For the open overdue tasks shown that [changeable] lets change; the
  /// button shows while there is one.
  final void Function(List<Task> overdue)? onReschedule;
  final bool Function(Task task)? changeable;

  Widget _item(BuildContext context, Task task, {required bool groups}) {
    final rows = articleRows[task.id];
    if (rows == null || rows.length < 2 && rows.first.subtaskCount == 0) {
      return _row(context, task);
    }
    // This fork: each article is one item of the card, its subtasks below
    // the main task between dividers, as in the project's list.
    return Column(
      key: ValueKey(task.id),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The group's line is the section's; in the card, dividers.
        for (final (i, row) in rows.indexed) ...[
          if (i > 0 && !groups) const Divider(height: 1),
          _row(context, row.task, row: row),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, Task task, {ProjectListRow? row}) {
    final l10n = context.l10n;
    final project = row != null && row.depth > 0 && row.parent != null
        ? (row.parent!.projectId == task.projectId
              ? null
              : projectsById[task.projectId])
        : projectsById[task.projectId];
    // The server refuses changes to the tasks of an archived project, which
    // a saved filter can list.
    final archived = isArchivedInTree(task.projectId, projectsById);
    return TaskRow(
      key: row == null ? ValueKey(task.id) : ValueKey((task.id, row.depth)),
      task: task,
      depth: row?.depth ?? 0,
      parentTitle: row?.parent?.title,
      subtasks: switch (onFoldedChanged) {
        final onFoldedChanged? when row != null && row.subtaskCount > 0 =>
          TaskRowSubtasks(
            count: row.subtaskCount,
            folded: row.folded,
            onFoldedChanged: (folded) => onFoldedChanged(task, folded: folded),
          ),
        _ => null,
      },
      now: now,
      minimumPriority: minimumPriority,
      projectTitle: project?.displayTitle(l10n),
      projectHexColor: project?.hexColor,
      pending: pendingIds.contains(task.id),
      onTap: () => openTaskDetail(context, task: task),
      onDoneChanged: archived
          ? null
          : (done) => onDoneChanged(task, done: done),
      onFavoriteChanged: archived
          ? null
          : (favorite) => onFavoriteChanged(task, favorite: favorite),
      onDueDate: onDueDate == null ? null : () => onDueDate!(task),
      onSelect: onSelect == null ? null : () => onSelect!(task),
      selection: selection?.call(task),
    );
  }

  Widget? _overdueAction(BuildContext context, DueSection section) {
    final onReschedule = this.onReschedule;
    if (onReschedule == null || section.group != DueGroup.overdue) return null;
    final changeable = this.changeable ?? (_) => true;
    final open = [
      for (final task in section.tasks)
        if (!task.done && changeable(task)) task,
    ];
    if (open.isEmpty) return null;
    return TextButton(
      onPressed: () => onReschedule(open),
      child: Text(context.l10n.overdueReschedule),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final groups = ref.watch(taskGroupsEverywhereProvider);
    if (sections.isEmpty && doneTasks.isEmpty) {
      return CenteredScrollView(
        header: header,
        maxWidth: ReadableWidth.list,
        child: emptyState,
      );
    }
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverReadableWidth.group(
          maxWidth: ReadableWidth.list,
          slivers: [
            if (header case final header?) NoticeSliver(notice: header),
            for (final section in sections)
              SliverTaskSection(
                title: dueSectionTitle(l10n, section.group),
                count: section.tasks.length,
                countLabel: l10n.sectionTaskCount(section.tasks.length),
                action: _overdueAction(context, section),
                titleColor: section.group == DueGroup.overdue
                    ? Theme.of(context).colorScheme.error
                    : null,
                itemCount: section.tasks.length,
                itemBuilder: (context, index) =>
                    _item(context, section.tasks[index], groups: groups),
              ),
            if (doneTasks.isNotEmpty)
              SliverTaskSection(
                title: l10n.projectTasksDoneSection,
                count: doneTasks.length,
                countLabel: l10n.sectionTaskCount(doneTasks.length),
                itemCount: doneTasks.length,
                itemBuilder: (context, index) =>
                    _row(context, doneTasks[index]),
              ),
            if (doneNote case final note? when doneTasks.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  listCardEdge,
                  8,
                  listCardEdge,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    note,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            // Room for the floating action button below the last row.
            const SliverSafeArea(
              top: false,
              sliver: SliverToBoxAdapter(child: SizedBox(height: fabClearance)),
            ),
          ],
        ),
      ],
    );
  }
}

String dueSectionTitle(AppLocalizations l10n, DueGroup group) =>
    switch (group) {
      DueGroup.overdue => l10n.sectionOverdue,
      DueGroup.today => l10n.sectionToday,
      DueGroup.nextSevenDays => l10n.sectionNextSevenDays,
      DueGroup.later => l10n.sectionLater,
      DueGroup.noDueDate => l10n.sectionNoDueDate,
    };
