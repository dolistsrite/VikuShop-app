import 'package:material_ui/material_ui.dart';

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

/// This fork: a row of the task page, in the look of the attribute card's
/// rows: a muted icon, the name in their font, an optional [trailing]
/// widget; 48 dp high.
class DetailPageRow extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String label;

  /// Null shows it disabled.
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final color = enabled
        ? colors.onSurfaceVariant
        : colors.onSurface.withValues(alpha: 0.38);
    final trailing = this.trailing;
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension - 8,
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ),
                if (trailing != null)
                  IconTheme.merge(
                    data: IconThemeData(size: 20, color: color),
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
