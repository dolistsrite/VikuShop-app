import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/common/presentation/section_semantics.dart';
import 'package:vikunja_mobile/features/tasks/application/relation_search.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_header.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_formatting.dart';

/// The relations other than subtasks and parents, grouped by kind, and
/// the card that adds one, alone while there is none. Without [onAdd] (no
/// account) that card is left out, and the section too when there is
/// nothing to show, see [shows].
///
/// This fork: no cards of its own, but one row of the task page's single
/// card, its heading, kinds and rows divided as the card's.
class RelatedTasksSection extends StatelessWidget {
  const new({
    required this.task,
    required this.onOpen,
    this.onRemove,
    this.onAdd,
    this.projectTitleOf,
    super.key,
  });

  final Task task;
  final ValueChanged<Task> onOpen;
  final void Function(TaskRelationKind kind, Task other)? onRemove;
  final VoidCallback? onAdd;

  final String? Function(Task other)? projectTitleOf;

  /// This fork: whether the section shows anything, for the task page's
  /// card, which leaves out the row it would take otherwise.
  static bool shows(Task task, {required bool canAdd}) =>
      canAdd || _groups(task).isNotEmpty;

  static List<(TaskRelationKind, List<Task>)> _groups(Task task) => [
    for (final kind in otherRelationKinds)
      if (task.relatedTasks[kind] case final others? when others.isNotEmpty)
        (kind, inCreationOrder(others)),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final groups = _groups(task);
    final onRemove = this.onRemove;
    if (!shows(task, canAdd: onAdd != null)) return const SizedBox.shrink();
    return SectionSemantics(
      child: SectionCardRows(
        children: [
          // This fork: the heading only over relations; without any the
          // row with Add relation stands alone.
          if (groups.isNotEmpty)
            DetailSectionHeader(
              title: l10n.taskDetailRelatedTasks,
              inCard: true,
              // This fork: as the Add relation row below.
              icon: Icons.account_tree_outlined,
            ),
          for (final (kind, others) in groups) ...[
            Padding(
              key: ValueKey(('kind', kind)),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
              child: Text(
                relationKindLabel(l10n, kind),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final other in others)
              RelationRow(
                key: ValueKey((kind, other.id)),
                task: other,
                projectTitle: projectTitleOf?.call(other),
                onOpen: () => onOpen(other),
                onRemove: onRemove == null ? null : () => onRemove(kind, other),
              ),
          ],
          if (onAdd case final onAdd?)
            DetailAddRow(
              // This fork: the row's icon says it adds.
              key: const ValueKey('add-relation'),
              label: l10n.taskRelationsTitle,
              icon: Icons.account_tree_outlined,
              onPressed: onAdd,
            ),
        ],
      ),
    );
  }
}

/// The tasks the sheet's task is a subtask of, each opening on tap.
class ParentTasksBlock extends StatelessWidget {
  const new({
    required this.parents,
    required this.onOpen,
    this.onRemove,
    this.actionsOf,
    this.projectTitleOf,
    super.key,
  });

  final List<Task> parents;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task>? onRemove;

  /// This fork (#83): the parent row's ⋮ menu, in place of [onRemove]'s
  /// button.
  final List<RelationRowAction> Function(Task parent)? actionsOf;
  final String? Function(Task parent)? projectTitleOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onRemove = this.onRemove;
    return SectionSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSectionHeader(title: l10n.taskDetailParentTask),
          SectionCard(
            margin: SectionCard.detailMargin,
            children: [
              for (final parent in parents)
                RelationRow(
                  key: ValueKey(parent.id),
                  task: parent,
                  projectTitle: projectTitleOf?.call(parent),
                  onOpen: () => onOpen(parent),
                  onRemove: onRemove == null ? null : () => onRemove(parent),
                  actions: actionsOf?.call(parent),
                  // This fork: an icon in a 48 dp box, as the page's other
                  // rows, so that the title begins at their text edge.
                  leading: SizedBox.square(
                    dimension: kMinInteractiveDimension,
                    child: Icon(
                      Icons.subdirectory_arrow_left,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
