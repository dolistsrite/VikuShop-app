import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

/// A task sheet section's card says it has nothing with this one muted
/// line, where nothing can be added.
class DetailEmptyLine extends StatelessWidget {
  const new({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The last row of a task sheet section's card, through which every
/// section adds to itself, and the card's only row while the section is
/// empty, as the attribute card's add line is for an unset property.
/// This fork: a [DetailPageRow] with the section's own [icon] and name.
class DetailAddRow extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.icon = Icons.add,
    super.key,
  });

  final String label;
  final IconData icon;

  /// Null shows it disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      DetailPageRow(icon: icon, label: label, onTap: onPressed);
}

/// This fork: a row of the task page in the look of the Add subtask
/// field: the icon in a 48 dp box, the name in its font and colour, an
/// optional [trailing] widget; at least 48 dp high. [semanticsLabel] is
/// read in place of [label], e.g. "Add due date" for "Due date".
class DetailPageRow extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.semanticsLabel,
    super.key,
  });

  final IconData icon;
  final String label;

  /// Null shows it disabled.
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final color = enabled
        ? colors.primary
        : colors.onSurface.withValues(alpha: 0.38);
    final trailing = this.trailing;
    // A node of its own: else its label joins the card's.
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          // As the Add subtask field: its icon box 4 dp in, its text 4 dp
          // after the box.
          padding: const EdgeInsetsDirectional.only(start: 4, end: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: kMinInteractiveDimension,
                  child: FieldIcon(icon, color: color),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    // This fork: as a set property's value, so that a row
                    // is as high set or not where its text grows; at the
                    // usual size the 48 dp minimum holds either.
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      label,
                      semanticsLabel: semanticsLabel,
                      style: theme.textTheme.bodyLarge?.copyWith(color: color),
                    ),
                  ),
                ),
                if (trailing != null)
                  IconTheme.merge(
                    data: IconThemeData(color: colors.onSurfaceVariant),
                    child: trailing,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
