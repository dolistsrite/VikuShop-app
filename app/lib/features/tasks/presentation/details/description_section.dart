import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/tasks/application/task_row_content.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_header.dart';
import 'package:vikunja_mobile/features/tasks/presentation/details/detail_section_rows.dart';
import 'package:vikunja_mobile/features/tasks/presentation/rich_text/rich_html.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_row_parts.dart';

/// The description's rows for the sheet's list: the heading with the
/// checklist's progress and, once there is a description, Edit; then the
/// card with the description, or Add description. [onEdit] opens the
/// editor; null where the description may not be changed.
///
/// This fork: no card of their own, but rows of the task page's single
/// card.
List<Widget> descriptionSection({
  required Task task,
  required ValueChanged<String> onLink,
  required ValueChanged<int> onTaskLink,
  required VoidCallback? onEdit,
  required void Function(String html, RichTaskItem item)? onToggleTaskItem,
  required List<TaskAttachment>? attachments,
}) => [
  // This fork: the heading only over a description; without one the card
  // with Add description stands alone, as MS To Do's note row.
  if (hasDescription(task))
    _DescriptionHeader(
      key: const ValueKey('description-heading'),
      task: task,
      onEdit: onEdit,
    ),
  // This fork: keeps its place among the card's rows, whose number changes.
  _Description(
    key: const ValueKey('description'),
    task: task,
    onLink: onLink,
    onTaskLink: onTaskLink,
    onAdd: onEdit,
    onToggleTaskItem: onToggleTaskItem,
    attachments: attachments,
  ),
];

class _DescriptionHeader extends StatelessWidget {
  const new({required this.task, required this.onEdit, super.key});

  final Task task;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final checklist = checklistStatistics(task.description);
    final onEdit = this.onEdit;
    return DetailSectionHeader(
      title: l10n.taskDetailDescription,
      inCard: true,
      // This fork: as the Add description row it replaces.
      icon: Icons.notes,
      trailing: checklist.total > 0
          ? ChecklistSummary(statistics: checklist, style: null)
          : null,
      actions: [
        if (onEdit != null && hasDescription(task))
          IconButton(
            onPressed: onEdit,
            tooltip: l10n.taskDetailEditDescription,
            icon: const Icon(Icons.edit_note),
          ),
      ],
    );
  }
}

/// Selectable rich text whose checkboxes take taps when [onToggleTaskItem]
/// is set; without visible content "Add description" when [onAdd] is set,
/// else "No description". With [onAdd] a tap on its text opens the editor
/// too, unless it lands on a link or a checkbox, while a long press still
/// selects.
class _Description extends StatefulWidget {
  const new({
    required this.task,
    required this.onLink,
    required this.onTaskLink,
    required this.onAdd,
    required this.onToggleTaskItem,
    required this.attachments,
    super.key,
  });

  final Task task;
  final ValueChanged<String> onLink;
  final ValueChanged<int> onTaskLink;
  final VoidCallback? onAdd;
  final void Function(String html, RichTaskItem item)? onToggleTaskItem;
  final List<TaskAttachment>? attachments;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  final _selectionArea = GlobalKey<SelectionAreaState>();
  var _selecting = false;

  /// Ends a selection, as the area's own tap would; else edits.
  void _tapped() {
    if (_selecting) {
      _selectionArea.currentState?.selectableRegion
        ?..hideToolbar()
        ..clearSelection();
      return;
    }
    widget.onAdd?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final task = widget.task;
    final onAdd = widget.onAdd;
    final empty = onAdd == null
        ? DetailEmptyLine(text: l10n.taskDetailNoDescription)
        : DetailAddRow(
            // This fork: the row's icon says it adds.
            key: const ValueKey('add-description'),
            label: l10n.taskDetailDescription,
            icon: Icons.notes,
            onPressed: onAdd,
          );
    if (!hasDescription(task)) return empty;
    return Padding(
      // This fork: the text at the card's text edge (56 dp, as its rows'),
      // a checklist's boxes in the icon column before it, 4 dp in; the gap
      // under it in the text, 8 dp under a closing checklist.
      padding: const EdgeInsetsDirectional.fromSTEB(4, 16, 16, 0),
      child: SelectionArea(
        key: _selectionArea,
        onSelectionChanged: (content) =>
            _selecting = content?.plainText.isNotEmpty ?? false,
        // Inside the area, so that its taps come first; links and
        // checkboxes lie deeper still and keep theirs.
        child: GestureDetector(
          onTap: onAdd == null ? null : _tapped,
          // Screen readers have Edit description in the heading.
          excludeFromSemantics: true,
          child: RichHtml(
            html: task.description,
            onLink: widget.onLink,
            onTaskLink: widget.onTaskLink,
            onToggleTaskItem: widget.onToggleTaskItem,
            style: theme.textTheme.bodyLarge,
            projectId: task.projectId,
            attachments: widget.attachments,
            textInset: kMinInteractiveDimension + 4,
            // This fork: 12 dp under a closing checklist, where the last
            // box's 48 dp tap target ends, so it reaches neither over the
            // line nor leaves a dead strip above it.
            endGap: (text: 16, checklist: 12),
            empty: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: empty,
            ),
          ),
        ),
      ),
    );
  }
}
