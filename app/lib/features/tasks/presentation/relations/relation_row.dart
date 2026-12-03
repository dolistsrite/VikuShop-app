import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

/// This fork (#83): an entry of a row's ⋮ menu.
typedef RelationRowAction = ({
  String label,
  IconData icon,
  VoidCallback onSelected,
});

/// One related task in a section card: its title, struck through when
/// done; a tap opens it and the trailing button removes the relation.
/// [leading] is a subtask's done control. This fork (#83): with [actions]
/// the trailing ⋮ opens a menu of them at the button instead.
class RelationRow extends StatelessWidget {
  const new({
    required this.task,
    required this.onOpen,
    this.onRemove,
    this.actions,
    this.leading,
    this.projectTitle,
    super.key,
  });

  final Task task;
  final VoidCallback onOpen;
  final VoidCallback? onRemove;

  /// The ⋮ menu's entries, in its order; none for no menu.
  final List<RelationRowAction>? actions;
  final Widget? leading;

  /// Shown for a task in another project than the one the sheet is about.
  final String? projectTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final projectTitle = this.projectTitle;
    final actions = this.actions;
    final hasButton = onRemove != null || (actions?.isNotEmpty ?? false);
    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(
        // The done control brings its own padding, as does the button.
        start: leading == null ? 16 : 4,
        end: hasButton ? 4 : 16,
      ),
      leading: leading,
      horizontalTitleGap: leading == null ? null : 4,
      title: Text(
        task.title,
        style: task.done
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: colors.onSurfaceVariant,
              )
            : null,
      ),
      // This fork: the task's labels too, as in the list's rows.
      subtitle: projectTitle == null && task.labels.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (projectTitle != null)
                  Text(
                    projectTitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                if (task.labels.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final label in task.labels)
                          LabelPill(label: label),
                      ],
                    ),
                  ),
              ],
            ),
      onTap: onOpen,
      trailing: actions != null && actions.isNotEmpty
          // A drop-down at the button, no sheet from below.
          ? PopupMenuButton<int>(
              tooltip: l10n.relationRowActions(task.title),
              icon: const Icon(Icons.more_vert),
              onSelected: (index) => actions[index].onSelected(),
              itemBuilder: (context) => [
                for (final (index, action) in actions.indexed)
                  PopupMenuItem(
                    value: index,
                    child: Row(
                      children: [
                        Icon(action.icon),
                        const SizedBox(width: 12),
                        Flexible(child: Text(action.label)),
                      ],
                    ),
                  ),
              ],
            )
          : onRemove == null
          ? null
          : IconButton(
              onPressed: onRemove,
              tooltip: l10n.taskRelationRemove,
              // This fork: the row's ⋮, as a step's in MS To Do; it asks
              // before it removes the relation.
              icon: const Icon(Icons.more_vert),
            ),
    );
  }
}
