import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/readable_app_bar.dart';
import 'package:vikunja_mobile/app/layout/readable_width.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/core/time/clock_tick_provider.dart';
import 'package:vikunja_mobile/features/common/presentation/centered_scroll_view.dart';
import 'package:vikunja_mobile/features/common/presentation/empty_state.dart';
import 'package:vikunja_mobile/features/common/presentation/refreshable_list.dart';
import 'package:vikunja_mobile/features/common/presentation/screen_title.dart';
import 'package:vikunja_mobile/features/overview/application/due_date_groups.dart';
import 'package:vikunja_mobile/features/overview/application/open_tasks_provider.dart';
import 'package:vikunja_mobile/features/projects/application/projects_provider.dart';
import 'package:vikunja_mobile/features/smart_lists/application/smart_list_providers.dart';
import 'package:vikunja_mobile/features/smart_lists/presentation/due_sections_list.dart';
import 'package:vikunja_mobile/features/sync/application/outbox_providers.dart';
import 'package:vikunja_mobile/features/tasks/application/account_context_providers.dart';
import 'package:vikunja_mobile/features/tasks/application/label_providers.dart';
import 'package:vikunja_mobile/features/tasks/application/minimum_priority_provider.dart';
import 'package:vikunja_mobile/features/tasks/presentation/bulk_task_actions.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_list_actions.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_selection.dart';

/// The open tasks with one label, grouped by due date like a saved
/// filter's list: what `done = false && labels in <id>` finds in a saved
/// filter's scope, from the local database. A label found by the search
/// opens it. A label created here stays open when its create is answered.
///
/// This fork: also without a label, every open task ("All open") or those
/// assigned to the user ([assignedToMe], "Assigned to me"), and with chips
/// that keep to what is valid today (no start date ahead, on at first)
/// and to one person: the shop view of a shopping list.
class LabelTasksScreen extends ConsumerStatefulWidget {
  const new({required this.labelId, this.assignedToMe = false, super.key});

  /// Null for every label.
  final int? labelId;
  final bool assignedToMe;

  @override
  ConsumerState<LabelTasksScreen> createState() => _LabelTasksScreenState();
}

class _LabelTasksScreenState extends ConsumerState<LabelTasksScreen>
    with
        RefreshableList<LabelTasksScreen>,
        TaskListActions<LabelTasksScreen>,
        TaskSelectionActions<LabelTasksScreen> {
  /// This fork's filters: valid today, and one person's id or none.
  var _validToday = true;
  int? _chosenPerson;
  var _personChosen = false;

  /// The person chosen, else, for "Assigned to me", the signed-in user,
  /// watched: it is null while the accounts load. Read during build only.
  int? get _person => _personChosen
      ? _chosenPerson
      : widget.assignedToMe
      ? ref.watch(activeUserIdProvider)
      : null;

  List<Task> _filtered(List<Task> tasks, DateTime now) => [
    for (final task in tasks)
      if ((!_validToday ||
              task.startDate == null ||
              !task.startDate!.isAfter(now)) &&
          (_person == null || task.assignees.any((user) => user.id == _person)))
        task,
  ];

  /// Everyone assigned to one of [tasks], by name.
  List<User> _people(List<Task> tasks) {
    final byId = <int, User>{
      for (final task in tasks)
        for (final user in task.assignees) user.id: user,
    };
    return byId.values.toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  Widget _filterChips(List<Task> tasks) {
    final l10n = context.l10n;
    final people = _people(tasks);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        spacing: 8,
        children: [
          FilterChip(
            key: const ValueKey('filter-valid-today'),
            label: Text(l10n.storeViewValidToday),
            selected: _validToday,
            showCheckmark: false,
            onSelected: (value) => setState(() => _validToday = value),
          ),
          for (final user in people)
            FilterChip(
              key: ValueKey(('filter-person', user.id)),
              label: Text(user.displayName),
              selected: _person == user.id,
              showCheckmark: false,
              onSelected: (value) => setState(() {
                _personChosen = true;
                _chosenPerson = value ? user.id : null;
              }),
            ),
        ],
      ),
    );
  }

  @override
  ProviderListenable<Object?> get repositoryProvider => taskRepositoryProvider;

  @override
  Future<void>? startRefresh() =>
      ref.read(taskRepositoryProvider)?.refreshOpenTasks();

  @override
  void onRepositoryReplaced() {
    super.onRepositoryReplaced();
    clearLeavingTasks();
    endSelection();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labelId = widget.labelId;
    final found = labelId == null
        ? const AsyncData<Label?>(null)
        : ref.watch(labelByIdProvider(labelId));
    final label = found.value;
    final all = labelId == null
        ? ref.watch(openTasksProvider)
        : ref.watch(labelTasksProvider(labelId));
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final projectsById = {for (final project in projects) project.id: project};
    final now = ref.watch(clockTickProvider);
    final minimumPriority = ref.watch(minimumPriorityProvider);
    final pendingIds =
        ref.watch(pendingTaskIdsProvider).unwrapPrevious().value ?? const {};
    final title = switch (labelId) {
      null when widget.assignedToMe => l10n.smartListAssignedToMe,
      null => l10n.smartListAllOpen,
      _ => label?.title ?? '',
    };
    final tasks = all.whenData((tasks) => _filtered(tasks, now));
    final selectable = [
      for (final task in tasks.value ?? const <Task>[])
        if (taskChangeable(task, projectsById)) task,
    ];
    final selectableIds = {for (final task in selectable) task.id};

    return selectionBackHandler(
      child: Scaffold(
        appBar: selecting
            ? selectionBar(selectable)
            : ReadableAppBar(
                maxWidth: ReadableWidth.list,
                title: ScreenTitle(title),
                actions: [
                  RefreshButton(onPressed: refreshing ? null : refresh),
                ],
              ),
        bottomNavigationBar: selecting ? selectionActionBar(selectable) : null,
        body: labelId != null && found.hasValue && label == null
            ? CenteredScrollView(
                maxWidth: ReadableWidth.list,
                child: EmptyState(
                  icon: Icons.label_off_outlined,
                  title: l10n.labelTasksGoneTitle,
                  body: l10n.labelTasksGoneBody,
                ),
              )
            : buildRefreshable(
                tasks,
                loadingLabel: l10n.projectTasksLoading,
                maxWidth: ReadableWidth.list,
                builder: (value, notice) => DueSectionsList(
                  sections: groupTasksByDueDate(withLeavingTasks(value), now),
                  projectsById: projectsById,
                  pendingIds: pendingIds,
                  now: now,
                  minimumPriority: minimumPriority,
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?notice,
                      _filterChips(all.value ?? const <Task>[]),
                    ],
                  ),
                  emptyState: EmptyState(
                    icon: Icons.label_outline,
                    title: l10n.labelTasksEmptyTitle,
                    body: l10n.labelTasksEmptyBody(title),
                  ),
                  onDoneChanged: (task, {required done}) =>
                      unawaited(setTaskDone(task, done: done)),
                  onFavoriteChanged: (task, {required favorite}) =>
                      unawaited(setTaskFavorite(task, favorite: favorite)),
                  onDueDate: (task) => unawaited(changeTaskDueDate(task)),
                  onSelect: startSelection,
                  selection: (task) => rowSelection(
                    task,
                    changeable: selectableIds.contains(task.id),
                  ),
                  onReschedule: selecting
                      ? null
                      : (tasks) => unawaited(
                          rescheduleTasks(
                            context,
                            ref,
                            tasks,
                            title: l10n.overdueRescheduleTitle(tasks.length),
                          ),
                        ),
                  changeable: (task) => taskChangeable(task, projectsById),
                ),
              ),
      ),
    );
  }
}
