import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/core/settings/user_settings_providers.dart';
import 'package:vikunja_mobile/core/text/project_titles.dart';
import 'package:vikunja_mobile/features/overview/application/open_tasks_provider.dart';
import 'package:vikunja_mobile/features/projects/application/projects_provider.dart';
import 'package:vikunja_mobile/features/tasks/application/one_subtask_level.dart';
import 'package:vikunja_mobile/features/tasks/application/relation_search.dart';
import 'package:vikunja_mobile/features/tasks/application/task_providers.dart';
import 'package:vikunja_mobile/features/tasks/presentation/pickers/picker_sheet.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_formatting.dart';

/// Lets the user pick a kind, first the user's default one, and another
/// task of this account for a new relation of [task]; null when dismissed.
/// Searches the tasks on this device, so it works offline.
///
/// This fork: with one level of subtasks it offers no kind and no task
/// that would make a second level, see [oneSubtaskLevelAllows].
Future<TaskRelationRef?> pickRelation(
  BuildContext context, {
  required Task task,
  TaskRelationKind? kind,
}) => showPickerSheet<TaskRelationRef>(
  context,
  heightFactor: 0.9,
  builder: (context, scrollController) => AddRelationSheet(
    task: task,
    scrollController: scrollController,
    initialKind: kind,
  ),
);

/// This fork (#83, #85): the new parent for [subtask], from the tasks that
/// are no subtask themselves, in the relation search on a page of its own
/// (the app's pages come without a transition); null when none is picked.
Future<Task?> pickNewParent(BuildContext context, {required Task subtask}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<Task>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(context.l10n.subtaskMoveTitle)),
          body: SafeArea(
            top: false,
            child: AddRelationSheet(
              task: subtask,
              initialKind: TaskRelationKind.parentTask,
              move: true,
            ),
          ),
        ),
      ),
    );

class AddRelationSheet extends ConsumerStatefulWidget {
  const new({
    required this.task,
    this.scrollController,
    this.initialKind,
    this.move = false,
    super.key,
  });

  final Task task;
  final ScrollController? scrollController;

  /// This fork (#83): picks a new parent for a subtask, which it pops: no
  /// kind to choose, only tasks without a parent of their own; the page's
  /// app bar names it, and the search field stays at the top (#85).
  final bool move;

  /// The kind chosen at first, else the user's default one.
  final TaskRelationKind? initialKind;

  @override
  ConsumerState<AddRelationSheet> createState() => _AddRelationSheetState();
}

class _AddRelationSheetState extends ConsumerState<AddRelationSheet> {
  final _query = TextEditingController();
  late TaskRelationKind _kind = _offered(
    widget.initialKind ??
        ref.read(userSettingsProvider).value?.defaultTaskRelationType ??
        TaskRelationKind.related,
  );
  bool _includeDone = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// This fork: the kinds that make no second level of subtasks.
  List<TaskRelationKind> get _kinds => [
    for (final kind in pickableRelationKinds)
      if (!ref.watch(oneSubtaskLevelProvider) ||
          oneSubtaskLevelAllows(widget.task, kind))
        kind,
  ];

  /// [kind] where it is offered, else Related.
  TaskRelationKind _offered(TaskRelationKind kind) =>
      !widget.move &&
          ref.read(oneSubtaskLevelProvider) &&
          !oneSubtaskLevelAllows(widget.task, kind)
      ? TaskRelationKind.related
      : kind;

  /// The open tasks, or with [_includeDone] every task without its lists
  /// and relations, and whether they have loaded.
  (List<Task>, bool) _tasks() {
    final tasks = ref.watch(
      _includeDone ? searchableTasksProvider : openTasksProvider,
    );
    return (tasks.value ?? const [], tasks.hasValue);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (tasks, loaded) = _tasks();
    final candidates = relationCandidates(
      tasks,
      task: widget.task,
      kind: _kind,
      query: _query.text,
      includeDone: _includeDone,
      oneSubtaskLevel: widget.move || ref.watch(oneSubtaskLevelProvider),
    );
    final move = widget.move;
    final searchField = Padding(
      padding: EdgeInsets.fromLTRB(16, move ? 8 : 0, 16, 8),
      child: TextField(
        controller: _query,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: l10n.addRelationSearch,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (move)
          searchField
        else
          PickerHeader(title: l10n.taskDetailAddRelation),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              if (!move)
                Padding(
                  padding: pickerFieldPadding(context),
                  child: DropdownButtonFormField<TaskRelationKind>(
                    initialValue: _kind,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.addRelationKind,
                    ),
                    items: [
                      for (final kind in _kinds)
                        DropdownMenuItem(
                          value: kind,
                          child: Text(
                            relationKindLabel(l10n, kind),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (kind) {
                      if (kind != null) setState(() => _kind = kind);
                    },
                  ),
                ),
              // This fork: why a kind is missing, see [_kinds].
              for (final (kind, hint) in [
                (TaskRelationKind.subtask, l10n.addRelationNoSubtask),
                (TaskRelationKind.parentTask, l10n.addRelationNoParent),
              ])
                if (!move && !_kinds.contains(kind))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
              if (!move) searchField,
              SwitchListTile.adaptive(
                value: _includeDone,
                onChanged: (value) => setState(() => _includeDone = value),
                title: Text(l10n.addRelationShowDone),
              ),
              for (final other in candidates)
                _CandidateRow(
                  task: other,
                  projectTitle: other.projectId == widget.task.projectId
                      ? null
                      : ref
                            .watch(projectByIdProvider(other.projectId))
                            ?.displayTitle(l10n),
                  onTap: () =>
                      Navigator.of(context)
                          .pop(move ? other : TaskRelationRef(_kind, other.id)),
                ),
              if (loaded && candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.addRelationNoMatches,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const new({required this.task, required this.onTap, this.projectTitle});

  final Task task;
  final VoidCallback onTap;
  final String? projectTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final projectTitle = this.projectTitle;
    return ListTile(
      leading: Icon(
        task.done ? Icons.check_circle : Icons.radio_button_unchecked,
        color: task.done ? colors.primary : colors.onSurfaceVariant,
        semanticLabel: task.done ? l10n.taskDone : null,
      ),
      title: Text(
        task.title,
        style: task.done
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: colors.onSurfaceVariant,
              )
            : null,
      ),
      subtitle: projectTitle == null ? null : Text(projectTitle),
      onTap: onTap,
    );
  }
}
