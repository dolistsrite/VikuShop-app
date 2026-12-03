import 'package:material_ui/material_ui.dart';

/// A section heading in the detail sheet in the primary colour, with
/// [trailing] (a count, a summary or a text button) after it, at the end
/// when both fit on one line, and icon buttons as [actions] at the end.
/// The heading and [trailing] are nodes of their own, so that heading
/// navigation lands on the title alone and the summary follows it.
class DetailSectionHeader extends StatelessWidget {
  const new({
    required this.title,
    this.trailing,
    this.actions = const [],
    this.inCard = false,
    this.icon,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final List<Widget> actions;

  /// This fork: a row of the task page's single card, at the card's
  /// dividers' inset instead of over a card.
  final bool inCard;

  /// This fork: in the card, the section's icon, as its add row shows it.
  /// With it the heading keeps that row's look (`DetailPageRow`: the icon
  /// in a 48 dp box, the name in its font at the text edge), so the row
  /// does not change its look when the first item comes.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trailing = this.trailing;
    final icon = inCard ? this.icon : null;
    return Padding(
      padding: icon != null
          // This fork: as a DetailPageRow.
          ? EdgeInsetsDirectional.only(start: 4, end: actions.isEmpty ? 16 : 4)
          : inCard
          ? EdgeInsetsDirectional.fromSTEB(16, 8, actions.isEmpty ? 16 : 4, 8)
          // This fork: over a card at the start of its rows' icons, not
          // 20 dp in: the card 16 dp in, the icon box 16 dp into it, and
          // 1 dp more, so that the title's ink (about 1 dp into its box)
          // meets the icons' (2 dp into theirs, as a calendar's or the done
          // circle's). A count at the end of the rows' values, 16 dp into
          // the card.
          : EdgeInsetsDirectional.fromSTEB(33, 16, actions.isEmpty ? 32 : 8, 4),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: icon != null ? kMinInteractiveDimension : 32,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              SizedBox.square(
                dimension: kMinInteractiveDimension,
                child: Icon(icon, color: colors.primary),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    headingLevel: 2,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: icon != null ? 4 : 0,
                      ),
                      child: Text(
                        title,
                        style:
                            (icon != null
                                    ? theme.textTheme.bodyLarge
                                    : theme.textTheme.titleSmall)
                                ?.copyWith(color: colors.primary),
                      ),
                    ),
                  ),
                  if (trailing != null)
                    Semantics(
                      container: true,
                      child: DefaultTextStyle.merge(
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        child: trailing,
                      ),
                    ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
