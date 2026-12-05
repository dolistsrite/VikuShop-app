import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/large_text.dart';
import 'package:vikunja_mobile/features/common/presentation/list_section_header.dart';
import 'package:vikunja_mobile/features/common/presentation/refreshable_list.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/common/presentation/section_semantics.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_group.dart';

/// One day of Upcoming's timeline: a date column (the day's number, filled
/// for today, its weekday and a line down to the next day) beside the
/// day's [title] and its task [rows] in a card; without rows "Nothing
/// planned". From 1.5 times the text size without the date column and its
/// line, so that the rows get the whole width; the titles say the dates.
class TimelineDay extends StatelessWidget {
  const new({
    required this.day,
    required this.title,
    required this.today,
    required this.rows,
    this.grouped = false,
    super.key,
  });

  /// Local midnight.
  final DateTime day;
  final String title;
  final bool today;
  final List<Widget> rows;

  /// This fork: the rows without a card, a line between them
  /// ([TaskGroup]).
  final bool grouped;

  static const _dateColumnWidth = 40.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // This fork: without the date column the heading stands on the cards'
    // edge itself, beside it a little in.
    final large = largeTextOf(context);
    final headingInset = large ? 0.0 : 4.0;
    final content = SectionSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListSectionHeader(
            title: title,
            count: rows.isEmpty ? null : rows.length,
            countLabel: rows.isEmpty
                ? null
                : l10n.sectionTaskCount(rows.length),
            padding: EdgeInsetsDirectional.fromSTEB(headingInset, 2, 4, 4),
          ),
          if (rows.isEmpty)
            Padding(
              padding: EdgeInsetsDirectional.only(start: headingInset),
              child: Text(
                l10n.upcomingNothingPlanned,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          for (var i = 0; i < rows.length; i++)
            if (grouped)
              TaskGroup(
                key: rows[i].key is LocalKey
                    ? ValueKey(('group', rows[i].key))
                    : null,
                divided: i > 0,
                // The column's own width, the section's edge is the card's.
                margin: 0,
                child: rows[i],
              )
            else
              SectionCardItem(
                key: rows[i].key is LocalKey ? rows[i].key : null,
                first: i == 0,
                last: i == rows.length - 1,
                child: rows[i],
              ),
        ],
      ),
    );
    if (large) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(listCardEdge, 0, listCardEdge, 16),
        child: content,
      );
    }
    return Padding(
      // This fork: the date column at the page's edge, as the cards are.
      padding: const EdgeInsets.symmetric(horizontal: listCardEdge),
      child: Stack(
        children: [
          if (rows.isNotEmpty)
            PositionedDirectional(
              start: _dateColumnWidth / 2 - 0.5,
              top: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 1,
                  child: ColoredBox(color: colors.outlineVariant),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DateColumn(day: day, today: today),
                const SizedBox(width: 12),
                Expanded(child: content),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The header says the date; this is its picture, and covers the line
/// behind it.
class _DateColumn extends StatelessWidget {
  const new({required this.day, required this.today});

  final DateTime day;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final locale = context.l10n.localeName;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ExcludeSemantics(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: ColoredBox(
          color: colors.surface,
          child: SizedBox(
            width: TimelineDay._dateColumnWidth,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                spacing: 2,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: today ? colors.primary : null,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: 36,
                      child: Center(
                        child: Text(
                          intl.DateFormat.d(locale).format(day),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: today ? colors.onPrimary : colors.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    intl.DateFormat.E(locale).format(day),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
