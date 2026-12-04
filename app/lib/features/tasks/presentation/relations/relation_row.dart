import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

/// This fork (#83): an entry of a row's ⋮ menu. A [destructive] one goes
/// after a divider, in the error colour, as Delete in the task page's menu.
final class RelationRowAction {
  const new({
    required this.label,
    required this.icon,
    required this.onSelected,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onSelected;
  final bool destructive;
}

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
              // This fork (#85): only as wide as its longest entry, which
              // stays on one line, up to the screen's width.
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 32,
              ),
              onSelected: (index) => actions[index].onSelected(),
              itemBuilder: (context) => [
                for (final (index, action) in actions.indexed) ...[
                  if (action.destructive && index > 0)
                    const PopupMenuDivider(height: 8),
                  _menuItem(index, action, colors),
                ],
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

  /// This fork (#85): a dense entry, 40 dp high at the usual text size and
  /// growing with it, with a narrow edge.
  PopupMenuItem<int> _menuItem(
    int index,
    RelationRowAction action,
    ColorScheme colors,
  ) {
    final color = action.destructive ? colors.error : null;
    return PopupMenuItem(
      value: index,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(action.icon, size: 20, color: color),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              action.label,
              style: color == null ? null : TextStyle(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
