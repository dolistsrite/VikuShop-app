import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

/// One field of a [CompactFieldRow]: its name above its value, a button
/// that opens the field's choices; without [onPressed] it only shows the
/// value, such as one the title sets.
@immutable
final class CompactField {
  const new({
    required this.icon,
    required this.label,
    required this.value,
    required this.onPressed,
    this.valueSemanticsLabel,
    this.valueLeading,
    this.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? valueSemanticsLabel;

  /// This fork: before the value, such as a priority's chevrons.
  final Widget? valueLeading;
  final VoidCallback? onPressed;
  final Key? key;
}

/// Fields side by side in one row, each as wide as the others: the new
/// task sheet's start date, due date and priority where the sheet is
/// compact. Screen readers hear each as a button named "field: value".
class CompactFieldRow extends StatelessWidget {
  const new({required this.fields, super.key});

  final List<CompactField> fields;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Row(
      children: [
        for (final (index, field) in fields.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(child: _FieldButton(field: field)),
        ],
      ],
    ),
  );
}

class _FieldButton extends StatelessWidget {
  const new({required this.field});

  final CompactField field;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = field.onPressed != null;
    return Semantics(
      key: field.key,
      button: true,
      enabled: enabled,
      label: '${field.label}: ${field.valueSemanticsLabel ?? field.value}',
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: field.onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: const Size(0, 56),
          alignment: AlignmentDirectional.centerStart,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                FieldIcon(field.icon, size: 16, color: colors.onSurfaceVariant),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    field.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                if (field.valueLeading case final leading?) ...[
                  leading,
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    field.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: enabled
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
