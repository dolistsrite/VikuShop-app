import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/theme/app_theme.dart';
import 'package:vikunja_mobile/app/theme/hex_color.dart';
import 'package:vikunja_mobile/app/theme/legible_color.dart';
import 'package:vikunja_mobile/features/common/presentation/user_avatar.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_formatting.dart';

/// The size of a meta line's icons: 14 dp, growing with the text up to
/// twice that, so that the overdue mark stays legible at large text sizes.
double metaIconSize(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14).clamp(14, 28);

/// The colour of urgent and up, an orange set apart from the error red,
/// which marks what is overdue; with [text] for a priority's name, which
/// needs more contrast than its flag.
Color urgentPriorityColor(BuildContext context, {bool text = false}) {
  // The high-contrast schemes give their text roles 7:1.
  final high = MediaQuery.highContrastOf(context);
  return legibleIn(
    context,
    _urgentOrange,
    minContrast: switch ((text, high)) {
      (true, true) => 7,
      (true, false) || (false, true) => 4.5,
      (false, false) => 3,
    },
  );
}

const _urgentOrange = Color(0xFFEF6C00);

/// This fork: a priority is drawn as chevrons alone, without its name:
/// low one down in grey, medium one up in the text colour, high two up in
/// amber, urgent three up in orange, do now four up in red. On in the
/// app; the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides) and get the flag and the name.
final priorityChevronsProvider = Provider<bool>((_) => true);

/// A priority as a flag and its name: urgent and up with a flag in
/// [urgentPriorityColor], high with an amber flag, lower ones muted.
/// This fork: see [priorityChevronsProvider].
class PriorityFlag extends ConsumerWidget {
  const new({required this.priority, super.key});

  final TaskPriority priority;

  /// In a list row, like the web's: an open task at or above the user's
  /// minimum priority.
  static bool showsOnRow(Task task, {required int minimumPriority}) =>
      !task.done &&
      task.priority != TaskPriority.unset &&
      task.priority.value >= minimumPriority;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (ref.watch(priorityChevronsProvider)) {
      return PriorityChevrons(priority: priority);
    }
    final (
      IconData icon,
      Color iconColor,
      Color textColor,
    ) = switch (priority.value) {
      >= 4 => (
        Icons.flag,
        urgentPriorityColor(context),
        urgentPriorityColor(context, text: true),
      ),
      3 => (Icons.flag, HighlightColors.of(context).highlight, colors.tertiary),
      _ => (
        Icons.outlined_flag,
        colors.onSurfaceVariant,
        colors.onSurfaceVariant,
      ),
    };
    final text = priorityLabel(l10n, priority);
    return _MetaItem(
      icon: icon,
      iconColor: iconColor,
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(color: textColor),
        semanticsLabel: l10n.prioritySemantics(text),
      ),
    );
  }
}

/// This fork: the chevrons of a priority, 15 dp high, the stroke 2 dp with
/// round ends; the Semantics label has its name.
class PriorityChevrons extends StatelessWidget {
  const new({required this.priority, super.key});

  final TaskPriority priority;

  /// How many chevrons, and whether they point up; an unset priority has
  /// none (the table draws a dash for it).
  static (int count, bool up) shapeOf(TaskPriority priority) =>
      switch (priority.value) {
        >= 5 => (4, true),
        4 => (3, true),
        3 => (2, true),
        2 => (1, true),
        1 => (1, false),
        _ => (0, true),
      };

  static Color colorOf(BuildContext context, TaskPriority priority) {
    final colors = Theme.of(context).colorScheme;
    return switch (priority.value) {
      // Dark: a saturated red; the scheme's error is a pale salmon there.
      >= 5 =>
        Theme.of(context).brightness == Brightness.dark
            ? legibleIn(context, const Color(0xFFFF5252), minContrast: 4.5)
            : legibleIn(context, colors.error),
      4 => urgentPriorityColor(context),
      3 => legibleIn(context, HighlightColors.of(context).highlight),
      2 => colors.onSurface,
      _ => colors.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final (count, up) = shapeOf(priority);
    return Semantics(
      label: context.l10n.prioritySemantics(
        priorityLabel(context.l10n, priority),
      ),
      excludeSemantics: true,
      child: CustomPaint(
        size: const Size(12, 15),
        painter: _ChevronPainter(
          count: count,
          up: up,
          color: colorOf(context, priority),
        ),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const new({required this.count, required this.up, required this.color});

  final int count;
  final bool up;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = count > 3 ? 1.75 : 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (count == 0) {
      final y = size.height / 2;
      canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), paint);
      return;
    }
    // Four, for do now, stand closer, in the same 15 dp.
    final tight = count > 3;
    const half = 5.0;
    final rise = tight ? 3.0 : 4.0;
    final step = tight ? 3.3 : 4.5;
    final span = rise + (count - 1) * step;
    final top = (size.height - span) / 2;
    // The stroke's left edge on the box's, flush with the title's text.
    final cx = size.width / 2;
    for (var i = 0; i < count; i++) {
      final y = top + i * step;
      final path = Path()
        ..moveTo(cx - half, up ? y + rise : y)
        ..lineTo(cx, up ? y : y + rise)
        ..lineTo(cx + half, up ? y + rise : y);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      old.count != count || old.up != up || old.color != color;
}

/// This fork: the neutral glyph of the priority's field icon, one chevron
/// up over one down, the scale of the levels' (up only, or down only), in
/// the 12 x 15 dp box of [PriorityChevrons] scaled by [scale]; 2 dp stroke
/// at 24 dp, as the Material icons.
class PriorityFieldGlyphPainter extends CustomPainter {
  const new({required this.color, this.scale = 1});

  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.scale(scale);
    final cx = size.width / scale / 2;
    const rise = 4.0;
    for (final (y, up) in const [(0.5, true), (10.0, false)]) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - 5, up ? y + rise : y)
          ..lineTo(cx, up ? y : y + rise)
          ..lineTo(cx + 5, up ? y + rise : y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PriorityFieldGlyphPainter old) =>
      old.color != color || old.scale != scale;
}

/// This fork: stands for the priority field's flag icon in the places that
/// take an [IconData] ([FieldIcon] draws it); never drawn as a glyph.
const priorityFieldIcon = IconData(0xF8FE, fontFamily: 'PriorityFieldIcon');

/// This fork: whether [priorityChevronsProvider] is on; off without a
/// provider scope above, as upstream's widget tests have none.
bool priorityChevronsOn(BuildContext context) =>
    context
        .findAncestorWidgetOfExactType<UncontrolledProviderScope>()
        ?.container
        .read(priorityChevronsProvider) ??
    false;

/// This fork: an icon that draws [priorityFieldIcon] as neutral chevrons
/// (one up over one down, in the colour of the icon theme) while
/// [priorityChevronsProvider] is on, and the flag outline otherwise; any
/// other icon as [Icon] does.
class FieldIcon extends StatelessWidget {
  const new(this.icon, {this.size, this.color, super.key});

  final IconData icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (icon != priorityFieldIcon) {
      return Icon(icon, size: size, color: color);
    }
    if (!priorityChevronsOn(context)) {
      return Icon(Icons.flag_outlined, size: size, color: color);
    }
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    // The chevrons' 2 dp stroke meets the Material icons' at 24 dp.
    final scale = side / 24;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: side,
        child: Center(
          child: CustomPaint(
            size: Size(12 * scale, 15 * scale),
            painter: PriorityFieldGlyphPainter(
              color:
                  color ??
                  theme.color ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
              scale: scale,
            ),
          ),
        ),
      ),
    );
  }
}

/// This fork: [priority] as [PriorityChevrons] draws it followed by its
/// name, for a choice of the levels, Unset with a dash; null while
/// [priorityChevronsProvider] is off, where the name stands alone.
Widget? priorityOptionLeading(BuildContext context, TaskPriority priority) =>
    priorityChevronsOn(context)
    ? SizedBox(
        width: 24,
        child: Center(child: PriorityChevrons(priority: priority)),
      )
    : null;

/// This fork: a choice chip's label, [priority]'s name; with the chevrons
/// before it while [priorityChevronsProvider] is on.
Widget priorityChoiceLabel(BuildContext context, TaskPriority priority) {
  final l10n = context.l10n;
  final name = priorityLabel(l10n, priority);
  final text = Text(name, semanticsLabel: l10n.prioritySemantics(name));
  if (!priorityChevronsOn(context)) return text;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: PriorityChevrons(priority: priority)),
      const SizedBox(width: 6),
      Flexible(child: text),
    ],
  );
}

/// This fork: [priority]'s chevrons alone as a chip's icon; the flag
/// outline while [priorityChevronsProvider] is off.
class PriorityGlyph extends StatelessWidget {
  const new({required this.priority, super.key});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) => priorityChevronsOn(context)
      ? Center(
          child: ExcludeSemantics(child: PriorityChevrons(priority: priority)),
        )
      : const Icon(Icons.flag_outlined);
}

/// This fork: a priority as chevrons plus its name, as the detail page and
/// the form's field show a set one; the name in the text colour.
class PriorityValue extends StatelessWidget {
  const new({required this.priority, super.key});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    if (!priorityChevronsOn(context)) {
      return Text(priorityLabel(context.l10n, priority));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: PriorityChevrons(priority: priority)),
        const SizedBox(width: 6),
        Flexible(child: Text(priorityLabel(context.l10n, priority))),
      ],
    );
  }
}

/// The Table view's priority: every value, Unset and a done task's
/// included, drawn as [PriorityFlag] draws it everywhere else.
class TablePriorityLabel extends StatelessWidget {
  const new({required this.priority, super.key});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) => PriorityFlag(priority: priority);
}

/// A table column's icon in the columns sheet; a row's dates lead with
/// theirs.
IconData tableColumnIcon(TableColumn column) => switch (column) {
  TableColumn.done => Icons.check_circle_outline,
  TableColumn.project => Icons.folder_outlined,
  TableColumn.title => Icons.title,
  TableColumn.priority => priorityFieldIcon,
  TableColumn.labels => Icons.label_outline,
  TableColumn.assignees => Icons.people_outline,
  TableColumn.commentCount => Icons.chat_bubble_outline,
  TableColumn.dueDate => Icons.calendar_today_outlined,
  TableColumn.startDate => Icons.event_available_outlined,
  TableColumn.endDate => Icons.event_busy_outlined,
  TableColumn.percentDone => Icons.donut_large,
  TableColumn.doneAt => Icons.task_alt,
  TableColumn.created => Icons.add_circle_outline,
  TableColumn.updated => Icons.update,
  TableColumn.createdBy => Icons.person_outline,
};

/// One of a table row's dates after the icon of its column, muted like
/// the web table's cells, an overdue due date too.
class TableDateItem extends StatelessWidget {
  const new({required this.column, required this.text, super.key});

  final TableColumn column;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return _MetaItem(
      icon: tableColumnIcon(column),
      iconColor: color,
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

/// A task's percent done as a ring and the whole percent, for a table
/// row.
class PercentDoneItem extends StatelessWidget {
  const new({required this.percent, super.key});

  /// 0 to 100.
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 12,
          child: CircularProgressIndicator(
            value: percent.clamp(0, 100) / 100,
            strokeWidth: 2,
            backgroundColor: colors.outlineVariant,
            color: colors.primary,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            context.l10n.projectTableCellPercent(percent),
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Who created a task: a small avatar and the name, for a table row.
class CreatedByItem extends StatelessWidget {
  const new({required this.user, super.key});

  final User user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        UserAvatar(user: user, radius: 8),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            user.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Done" in a small pill, for a done task where a card or a table row
/// says so.
class DoneBadge extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          context.l10n.taskDoneSemantics,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

enum DueTone {
  overdue,
  today,
  later,
  done;

  // This fork (#104): with [dayBased] a task is overdue from the day after its
  // due day (`isOverdueByDay`), not from its due minute.
  static DueTone of(Task task, {required DateTime now, bool dayBased = false}) {
    final due = task.dueDate;
    if (task.done || due == null) return done;
    if (dayBased ? isOverdueByDay(task, now) : task.isOverdue(now)) {
      return overdue;
    }
    final local = due.toLocal();
    final today = now.toLocal();
    return local.year == today.year &&
            local.month == today.month &&
            local.day == today.day
        ? DueTone.today
        : later;
  }
}

/// A due date with a calendar icon: in the primary colour when due later
/// today, muted otherwise; an overdue one in the error colour and with its
/// own icon, so that the colour is not its only sign.
class DueBadge extends StatelessWidget {
  const new({
    required this.text,
    required this.tone,
    this.semanticsLabel,
    super.key,
  });

  final String text;
  final DueTone tone;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = switch (tone) {
      DueTone.overdue => colors.error,
      DueTone.today => colors.primary,
      DueTone.later || DueTone.done => colors.onSurfaceVariant,
    };
    return _MetaItem(
      // The home-screen widgets mark an overdue row the same way.
      icon: tone == DueTone.overdue
          ? Icons.error_outline
          : Icons.calendar_today_outlined,
      iconColor: color,
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(color: color),
        semanticsLabel: semanticsLabel,
      ),
    );
  }
}

/// A task's comment count, in the primary colour with a dot on the icon
/// while a comment by someone else is unread, as on the web.
class CommentCount extends StatelessWidget {
  const new({required this.count, required this.unread, super.key});

  final int count;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = unread ? colors.primary : colors.onSurfaceVariant;
    final iconSize = metaIconSize(context);
    return Semantics(
      label: unread
          ? l10n.taskCommentCountUnread(count)
          : l10n.taskCommentCount(count),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: iconSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.chat_bubble_outline, size: iconSize, color: color),
                if (unread)
                  PositionedDirectional(
                    top: -2,
                    end: -3,
                    child: Container(
                      key: const ValueKey('unread-dot'),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              Material.maybeOf(context)?.color ??
                              colors.surface,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: unread ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// A label as a small pill in its colour from the server, with black or
/// white text as on the web, which keeps at least 4.5:1; without a
/// colour in the secondary container colour. With [onTap] it is a button
/// that shows the label's tasks, with a tap target of the minimum height.
///
/// This fork (#44): one small size everywhere, in lists, search, subtask
/// rows and on the task page alike: 11 sp text, tight lines, a narrow edge.
class LabelPill extends StatelessWidget {
  const new({required this.label, this.onTap, super.key});

  final Label label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = parseHexColor(label.hexColor);
    final (fill, foreground) = background == null
        ? (colors.secondaryContainer, colors.onSecondaryContainer)
        : (background, contrastingTextColor(background));
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          label.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: foreground,
            fontSize: 11,
            height: 1.2,
          ),
          semanticsLabel: context.l10n.labelSemantics(label.title),
        ),
      ),
    );
    final onTap = this.onTap;
    if (onTap == null) return pill;
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.labelsShowTasks(label.title),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Align(widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}

/// An item of a task's meta line: an icon of [metaIconSize] before its
/// text.
class _MetaItem extends StatelessWidget {
  const new({required this.icon, required this.iconColor, required this.child});

  final IconData icon;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: FieldIcon(icon, size: metaIconSize(context), color: iconColor),
      ),
      const SizedBox(width: 4),
      Flexible(child: child),
    ],
  );
}
