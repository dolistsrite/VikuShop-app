import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/features/common/presentation/list_section_header.dart';
import 'package:vikunja_mobile/features/common/presentation/refreshable_list.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';

/// This fork: the pages with task rows other than a list (Overview,
/// Upcoming, the smart lists, the search, a label's tasks) show a task with
/// its subtasks as a group without a card, a line only between groups, as
/// the lists do. On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides) and get the cards.
final taskGroupsEverywhereProvider = Provider<bool>((_) => true);

/// A task with its subtasks in this fork's pages: no card, a hairline above
/// it from the previous group's edge to the other, as wide as the rows.
class TaskGroup extends StatelessWidget {
  const new({
    required this.child,
    required this.divided,
    this.margin = listCardEdge,
    super.key,
  });

  /// On each side, between the page's edge and the rows, unless [margin].
  static const double edge = listCardEdge;

  final Widget child;

  /// A group precedes it in the section.
  final bool divided;

  /// On each side, between the list's edge and the rows.
  final double margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: margin),
    // Transparent, for the rows' ink to paint on.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (divided)
            Divider(
              height: 1,
              thickness: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          child,
        ],
      ),
    ),
  );
}

/// [SliverSectionCard] for task rows: with [taskGroupsEverywhereProvider]
/// each item is a [TaskGroup] under the header, the first without a line
/// below the heading; without it the card.
class SliverTaskSection extends ConsumerWidget {
  const new({
    required this.itemCount,
    required this.itemBuilder,
    this.title,
    this.count,
    this.countLabel,
    this.action,
    this.titleColor,
    super.key,
  });

  final int itemCount;

  /// An item is a task, or a task with its subtasks in a column.
  final NullableIndexedWidgetBuilder itemBuilder;
  final String? title;
  final int? count;
  final String? countLabel;
  final Widget? action;
  final Color? titleColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = this.title;
    if (!ref.watch(taskGroupsEverywhereProvider)) {
      return SliverSectionCard(
        title: title,
        count: count,
        countLabel: countLabel,
        action: action,
        titleColor: titleColor,
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      );
    }
    return SliverMainAxisGroup(
      slivers: [
        if (title != null)
          SliverToBoxAdapter(
            child: ListSectionHeader(
              title: title,
              count: count,
              countLabel: countLabel,
              action: action,
              color: titleColor,
              padding: SectionCard.headerPadding,
            ),
          ),
        SliverList.builder(
          itemCount: itemCount,
          itemBuilder: (context, index) {
            final item = itemBuilder(context, index);
            if (item == null) return null;
            return TaskGroup(
              key: item.key is LocalKey ? ValueKey(('group', item.key)) : null,
              divided: index > 0,
              child: item,
            );
          },
        ),
      ],
    );
  }
}
