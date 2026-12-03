import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/tasks/application/one_subtask_level.dart';
import 'package:vikunja_mobile/features/tasks/application/relation_search.dart';
import 'package:vikunja_mobile/features/tasks/application/task_providers.dart'
    show taskByIdProvider;
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_header.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_formatting.dart';

/// This fork's page for a task's relations, as a shopping list needs them:
/// the task it is a subtask of, its subtasks, Duplicate, and the other
/// kinds folded under More relations. [onAdd] picks a task for a new
/// relation of the kind given, any kind for null; [onRemove] asks before
/// it removes one. Null callbacks leave the task as it is. With one level
/// of subtasks a subtask offers no Add subtask, a task with subtasks no
/// Add parent task.
class TaskRelationsPage extends ConsumerWidget {
  const new({
    required this.initial,
    required this.onOpen,
    this.onAdd,
    this.onRemove,
    this.onDuplicate,
    super.key,
  });

  /// The task as the page opened on; the page follows its later changes.
  final Task initial;
  final ValueChanged<Task> onOpen;
  final void Function(TaskRelationKind? kind)? onAdd;
  final void Function(TaskRelationKind kind, Task other)? onRemove;
  final VoidCallback? onDuplicate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = ref.watch(taskByIdProvider(initial.id)).value ?? initial;
    final onAdd = this.onAdd;
    final onRemove = this.onRemove;
    final onDuplicate = this.onDuplicate;
    final oneLevel = ref.watch(oneSubtaskLevelProvider);
    bool offers(TaskRelationKind kind) =>
        onAdd != null && (!oneLevel || oneSubtaskLevelAllows(task, kind));
    bool shows(TaskRelationKind kind, List<Task> related) =>
        !oneLevel || related.isNotEmpty || offers(kind);

    List<Widget> rows(TaskRelationKind kind, List<Task> others) => [
      for (final other in others)
        RelationRow(
          key: ValueKey((kind, other.id)),
          task: other,
          onOpen: () => onOpen(other),
          onRemove: onRemove == null ? null : () => onRemove(kind, other),
        ),
    ];

    final others = [
      for (final kind in otherRelationKinds)
        if (task.relatedTasks[kind] case final tasks? when tasks.isNotEmpty)
          (kind, tasks),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.taskRelationsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // This fork: with one level of subtasks a section with nothing
          // to show or add is left out.
          if (shows(TaskRelationKind.parentTask, task.parentTasks)) ...[
            DetailSectionHeader(title: l10n.taskDetailParentTask),
            SectionCard(
              children: [
                ...rows(TaskRelationKind.parentTask, task.parentTasks),
                if (onAdd != null && offers(TaskRelationKind.parentTask))
                  DetailAddRow(
                    key: const ValueKey('relations-add-parent'),
                    label: l10n.taskRelationsAddParent,
                    onPressed: () => onAdd(TaskRelationKind.parentTask),
                  ),
              ],
            ),
          ],
          if (shows(TaskRelationKind.subtask, task.subtasks)) ...[
            DetailSectionHeader(title: l10n.taskDetailSubtasks),
            SectionCard(
              children: [
                ...rows(TaskRelationKind.subtask, task.subtasks),
                if (onAdd != null && offers(TaskRelationKind.subtask))
                  DetailAddRow(
                    key: const ValueKey('relations-add-subtask'),
                    label: l10n.taskRelationsAddSubtask,
                    onPressed: () => onAdd(TaskRelationKind.subtask),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SectionCard(
            children: [
              if (onDuplicate != null)
                ListTile(
                  key: const ValueKey('relations-duplicate'),
                  leading: const Icon(Icons.content_copy_outlined),
                  title: Text(l10n.taskDuplicate),
                  onTap: onDuplicate,
                ),
              ExpansionTile(
                key: const ValueKey('relations-more'),
                leading: const Icon(Icons.link),
                title: Text(l10n.taskRelationsMore),
                initiallyExpanded: others.isNotEmpty,
                shape: const Border(),
                children: [
                  for (final (kind, tasks) in others) ...[
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        20,
                        4,
                        20,
                        4,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(relationKindLabel(l10n, kind)),
                      ),
                    ),
                    ...rows(kind, tasks),
                  ],
                  if (onAdd != null)
                    DetailAddRow(
                      label: l10n.taskDetailAddRelation,
                      onPressed: () => onAdd(null),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
