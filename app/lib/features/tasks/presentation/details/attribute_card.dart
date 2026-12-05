import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/theme/app_theme.dart';
import 'package:vikunja_mobile/core/settings/reminders_hidden.dart';
import 'package:vikunja_mobile/core/settings/repeats_hidden.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/common/presentation/user_avatar.dart';
import 'package:vikunja_mobile/features/tasks/application/task_row_content.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/attribute_editors.dart';
import 'package:vikunja_mobile/features/tasks/presentation/edit/task_edit_page.dart';
import 'package:vikunja_mobile/features/tasks/presentation/moment_formatter.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_formatting.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

/// The attribute card's rows for the sheet's list, none when the card
/// would be empty. This fork: no gap and no card of its own, but the
/// first row of the task page's single card, with the task's dates, priority,
/// progress, repeat, reminders, labels and assignees, and among them the
/// rows of the [AddAttributeLine] for what is unset and has its callback,
/// all in the order of [AttributeSlot] (#48), with short names. The due date,
/// priority and reminder rows are buttons where their callback is set; the
/// start and end date, progress, repeat and assignee rows open the edit
/// page at their field through [onEditField]; the label pills open
/// [onOpenLabel]. [remindersNote] goes under the reminders row.
///
/// This fork: [onChangeStartDate] and [onChangeEndDate], where set, change
/// those dates in place instead, as [onChangeDueDate] does the due date;
/// [onChangeAssignees], where set, the assignees, as [onChangeLabels] does
/// the labels.
List<Widget> attributeSection(
  BuildContext context, {
  required Task task,
  required MomentFormatter formatter,
  required DateTime now,
  required ValueChanged<Label> onOpenLabel,
  required VoidCallback? onChangeDueDate,
  required VoidCallback? onChangePriority,
  required VoidCallback? onChangeReminders,
  required VoidCallback? onChangeLabels,
  required VoidCallback? onAddReminder,
  ValueChanged<TaskEditField>? onEditField,
  Widget? remindersNote,
  VoidCallback? onChangeStartDate,
  VoidCallback? onChangeEndDate,
  VoidCallback? onChangeAssignees,
}) {
  final l10n = context.l10n;
  // This fork (#105): no reminder rows, set or unset.
  final remindersHidden = remindersHiddenIn(context);
  final colors = Theme.of(context).colorScheme;
  // This fork (#108): no repeat row.
  final repeat = repeatsHiddenIn(context) ? null : formatRepeat(l10n, task);
  final percent = (task.percentDone * 100).round();
  _Attribute dateAttribute(
    IconData icon,
    String label,
    DateTime moment, {
    String? semanticsText,
    TextStyle? style,
    Color? iconColor,
    VoidCallback? onTap,
    String? tapHint,
  }) => _Attribute.text(
    icon: icon,
    iconColor: iconColor,
    label: label,
    text: formatter.taskAbsolute(moment),
    semanticsText: semanticsText ?? formatter.taskSemanticsLabel(moment),
    style: style,
    onTap: onTap,
    tapHint: tapHint,
  );
  VoidCallback? edit(TaskEditField field) => switch (onEditField) {
    final onEdit? => () => onEdit(field),
    null => null,
  };
  final dueTone = DueTone.of(task, now: now, dayBased: formatter.dateOnly);
  // This fork: the start and end date in place where they may be.
  final changeStartDate = onChangeStartDate ?? edit(TaskEditField.startDate);
  final changeEndDate = onChangeEndDate ?? edit(TaskEditField.endDate);
  // This fork: the assignees in place too.
  final changeAssignees = onChangeAssignees ?? edit(TaskEditField.assignees);
  // This fork: each set row with its slot, see [AttributeSlot].
  final attributes = <(AttributeSlot, _Attribute)>[
    // The start before the due date, as on a calendar.
    if (task.startDate case final startDate?)
      (
        AttributeSlot.start,
        dateAttribute(
          Icons.event_available_outlined,
          l10n.taskDetailRowStart,
          startDate,
          onTap: changeStartDate,
          tapHint: l10n.taskDetailChangeStartDate,
        ),
      ),
    if (task.dueDate case final dueDate?)
      (
        AttributeSlot.due,
        dateAttribute(
          dueTone == DueTone.overdue
              ? Icons.error_outline
              : Icons.calendar_today_outlined,
          l10n.taskDetailRowDue,
          dueDate,
          semanticsText: dueTone == DueTone.overdue
              ? l10n.taskOverdueSemantics(formatter.taskSpokenAbsolute(dueDate))
              : null,
          // This fork: in the values' plain weight; the colour alone signals,
          // today's as the list's due badge.
          style: TextStyle(
            color: switch (dueTone) {
              DueTone.overdue => colors.error,
              DueTone.today => colors.primary,
              DueTone.later => colors.onSurface,
              DueTone.done => colors.onSurfaceVariant,
            },
          ),
          // This fork (#76): an overdue date's icon in its text's red.
          iconColor: dueTone == DueTone.overdue ? colors.error : null,
          onTap: onChangeDueDate,
          tapHint: l10n.taskDetailChangeDueDate,
        ),
      ),
    if (task.endDate case final endDate?)
      (
        AttributeSlot.end,
        dateAttribute(
          Icons.event_busy_outlined,
          l10n.taskDetailRowEnd,
          endDate,
          onTap: changeEndDate,
          tapHint: l10n.taskDetailChangeEndDate,
        ),
      ),
    // This fork: by how often they are used, labels before priority.
    if (task.labels.isNotEmpty)
      (
        AttributeSlot.labels,
        _Attribute(
          icon: Icons.label_outline,
          label: l10n.taskDetailLabels,
          merge: false,
          // This fork: the pills' tap targets are 48 dp high already, so one
          // row of them is as high as the other rows.
          valuePadding: EdgeInsets.zero,
          // This fork: the row changes the labels, the pills open their
          // labels' tasks.
          onTap: onChangeLabels,
          tapHint: l10n.taskDetailChangeLabels,
          value: (alignment) => Wrap(
            alignment: alignment,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final label in rowLabels(task.labels))
                LabelPill(label: label, onTap: () => onOpenLabel(label)),
            ],
          ),
        ),
      ),
    if (task.priority != TaskPriority.unset)
      (
        AttributeSlot.priority,
        _Attribute(
          icon: priorityFieldIcon,
          label: l10n.taskDetailPriority,
          value: (_) => _PriorityValue(priority: task.priority),
          onTap: onChangePriority,
          tapHint: l10n.taskDetailChangePriority,
        ),
      ),
    if (percent > 0)
      (
        AttributeSlot.progress,
        _Attribute.text(
          icon: Icons.percent,
          label: l10n.taskDetailProgress,
          text: l10n.taskPercentDone(percent),
          onTap: edit(TaskEditField.progress),
          tapHint: l10n.taskDetailChangeProgress,
        ),
      ),
    if (repeat != null)
      (
        AttributeSlot.repeat,
        _Attribute.text(
          icon: Icons.repeat,
          label: l10n.taskDetailRepeat,
          text: repeat,
          onTap: edit(TaskEditField.repeat),
          tapHint: l10n.taskDetailChangeRepeat,
        ),
      ),
    if (!remindersHidden && task.reminders.isNotEmpty)
      (
        AttributeSlot.reminders,
        _Attribute.text(
          icon: Icons.alarm_outlined,
          label: l10n.taskDetailRowReminder,
          text: [
            for (final reminder in task.reminders)
              formatReminder(
                l10n,
                reminder,
                formatAbsolute: formatter.absolute,
              ),
          ].join('\n'),
          semanticsText: [
            for (final reminder in task.reminders)
              formatReminder(
                l10n,
                reminder,
                formatAbsolute: formatter.spokenAbsolute,
              ),
          ].join('\n'),
          onTap: onChangeReminders,
          tapHint: l10n.taskDetailEditReminders,
          note: remindersNote,
        ),
      ),
    if (task.assignees.isNotEmpty)
      (
        AttributeSlot.assignees,
        _Attribute(
          // This fork (#70): the unset row's icon, set or not.
          icon: Icons.person_add_outlined,
          label: l10n.taskDetailRowAssign,
          onTap: changeAssignees,
          tapHint: l10n.taskDetailChangeAssignees,
          value: (alignment) => Wrap(
            alignment: alignment,
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final user in task.assignees) _Assignee(user: user),
            ],
          ),
        ),
      ),
  ];
  final addDueDate = task.dueDate == null ? onChangeDueDate : null;
  final addStartDate = task.startDate == null ? changeStartDate : null;
  // This fork: the end date set as the start date (#64).
  final addEndDate = task.endDate == null ? changeEndDate : null;
  final addPriority = task.priority == TaskPriority.unset
      ? onChangePriority
      : null;
  final addFirstReminder = !remindersHidden && task.reminders.isEmpty
      ? onAddReminder
      : null;
  final addLabel = task.labels.isEmpty ? onChangeLabels : null;
  final addAssignees = task.assignees.isEmpty ? changeAssignees : null;
  final unset = AddAttributeLine(
    onDueDate: addDueDate,
    onStartDate: addStartDate,
    onEndDate: addEndDate,
    onPriority: addPriority,
    onReminder: addFirstReminder,
    onLabel: addLabel,
    onAssignees: addAssignees,
  ).rows(context);
  // This fork: the set and the unset rows in one order, see
  // [AttributeSlot], instead of the unset ones last.
  final set = {for (final (slot, attribute) in attributes) slot: attribute};
  final rows = [
    for (final slot in AttributeSlot.values) ?set[slot] ?? unset[slot],
  ];
  if (rows.isEmpty) return const [];
  return [
    _AttributeCard(
      key: const ValueKey('attributes'),
      attributes: [for (final (_, attribute) in attributes) attribute],
      rows: rows,
    ),
  ];
}

/// The attribute card, whose rows share one column for their names, as
/// wide as the widest name on one line, so that they line up and go from
/// side by side to stacked together.
///
/// This fork: [rows] are the card's rows, the [attributes] among the rows
/// that set a property, in one order.
class _AttributeCard extends StatelessWidget {
  const new({required this.attributes, required this.rows, super.key});

  final List<_Attribute> attributes;
  final List<Widget> rows;

  static const _minLabelWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final style = _Attribute.nameStyle(context);
    final direction = Directionality.of(context);
    double widthOf(String label) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textScaler: textScaler,
        textDirection: direction,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // Android 14 and later scale text nonlinearly: the minimum grows as the
    // names' own size does, not as a font size of 96.
    final size = style?.fontSize ?? 14;
    final minWidth = _minLabelWidth * textScaler.scale(size) / size;
    final width = attributes
        .map((attribute) => widthOf(attribute.label))
        .fold(minWidth, math.max)
        .ceilToDouble();
    return _NameColumn(
      width: width,
      // This fork: rows of the page's card, see above.
      child: SectionCardRows(children: rows),
    );
  }
}

class _NameColumn extends InheritedWidget {
  const new({required this.width, required super.child});

  final double width;

  @override
  bool updateShouldNotify(_NameColumn oldWidget) => width != oldWidget.width;
}

/// One row of the attribute card: an icon, the name in the card's column
/// and the value at the end; the value goes under the name when the two do
/// not fit side by side, as at a large text size. [value] gets the
/// alignment of the side it is on. With [onTap] the whole row is a button,
/// whose tap [tapHint] names. [note] goes under the row, outside its
/// button.
class _Attribute extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.merge = true,
    this.valuePadding = const EdgeInsets.symmetric(vertical: 8),
    this.onTap,
    this.tapHint,
    this.note,
  });

  factory text({
    required IconData icon,
    required String label,
    required String text,
    String? semanticsText,
    TextStyle? style,
    Color? iconColor,
    VoidCallback? onTap,
    String? tapHint,
    Widget? note,
  }) => _Attribute(
    icon: icon,
    iconColor: iconColor,
    label: label,
    onTap: onTap,
    tapHint: tapHint,
    note: note,
    value: (alignment) => Text(
      text,
      semanticsLabel: semanticsText,
      style: style,
      textAlign: alignment == WrapAlignment.end
          ? TextAlign.end
          : TextAlign.start,
    ),
  );

  final IconData icon;

  /// The [icon]'s colour, primary when null.
  final Color? iconColor;
  final String label;
  final Widget Function(WrapAlignment alignment) value;

  /// False when [value] holds buttons, each of which a screen reader must
  /// reach on its own.
  final bool merge;

  /// Around [value] beside the name.
  final EdgeInsetsGeometry valuePadding;

  final VoidCallback? onTap;
  final String? tapHint;
  final Widget? note;

  static const _minValueWidth = 120.0;

  /// Bold under the platform's bold text setting, as [Text] draws it, so
  /// that the card measures what is drawn.
  static TextStyle? nameStyle(BuildContext context) {
    final theme = Theme.of(context);
    // This fork: as the text of the rows below the card's.
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.primary,
    );
    return MediaQuery.boldTextOf(context)
        ? style?.merge(const TextStyle(fontWeight: FontWeight.bold))
        : style;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelWidth = context
        .dependOnInheritedWidgetOfExactType<_NameColumn>()!
        .width;
    final name = Text(label, style: nameStyle(context));
    // This fork: the icon in a box as wide as the rows' below the card,
    // so that all of the page's texts begin at one edge.
    final glyph = SizedBox.square(
      dimension: kMinInteractiveDimension,
      child: FieldIcon(icon, color: iconColor ?? colors.primary),
    );
    const gap = 4.0;
    final padded = DefaultTextStyle.merge(
      // This fork: the values in onSurface, under the names in primary;
      // a value's own style, as the due date's tone, still wins.
      style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurface),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, end: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide =
                  constraints.maxWidth -
                      kMinInteractiveDimension -
                      gap -
                      labelWidth -
                      16 >=
                  _minValueWidth;
              if (!sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    glyph,
                    const SizedBox(width: gap),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [name, value(WrapAlignment.start)],
                        ),
                      ),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  glyph,
                  const SizedBox(width: gap),
                  // At least the column: a name a fraction wider than
                  // measured takes from the value instead of wrapping.
                  ConstrainedBox(
                    constraints: BoxConstraints(minWidth: labelWidth),
                    child: name,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: valuePadding,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: value(WrapAlignment.end),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    final onTap = this.onTap;
    final row = onTap == null
        ? padded
        : Semantics(
            button: true,
            onTapHint: tapHint,
            child: InkWell(onTap: onTap, child: padded),
          );
    // Unmerged, the row is still a node of its own: else its name would
    // join the card's node, ahead of the rows above it.
    final node = merge
        ? MergeSemantics(child: row)
        : Semantics(container: true, child: row);
    final note = this.note;
    if (note == null) return node;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [node, note],
    );
  }
}

/// The priority with its flag, coloured as in the task rows: urgent and up
/// in [urgentPriorityColor], amber for high, muted below. This fork: the
/// text in the values' style, not coloured.
class _PriorityValue extends StatelessWidget {
  const new({required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    // This fork: chevrons in the level's colour and the name.
    if (priorityChevronsOn(context)) {
      return PriorityValue(priority: priority);
    }
    final colors = Theme.of(context).colorScheme;
    final (icon, color) = switch (priority.value) {
      >= 4 => (Icons.flag, urgentPriorityColor(context)),
      3 => (Icons.flag, HighlightColors.of(context).highlight),
      _ => (Icons.outlined_flag, colors.onSurfaceVariant),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        // This fork: the text as every value's, the flag alone coloured.
        Flexible(child: Text(priorityLabel(context.l10n, priority))),
      ],
    );
  }
}

class _Assignee extends StatelessWidget {
  const new({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      UserAvatar(user: user, radius: 12),
      const SizedBox(width: 6),
      Flexible(child: Text(user.displayName)),
    ],
  );
}
