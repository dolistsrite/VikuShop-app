import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/readable_width.dart';
import 'package:vikunja_mobile/app/layout/window_layout.dart';
import 'package:vikunja_mobile/app/widgets/compact_chip_target.dart';
import 'package:vikunja_mobile/core/repositories/task_lists.dart';
import 'package:vikunja_mobile/features/common/presentation/option_sheet.dart';
import 'package:vikunja_mobile/features/projects/presentation/project_view_labels.dart';
import 'package:vikunja_mobile/features/sync/presentation/sync_progress_bar.dart';

/// Below a project's title: its progress and the views as tabs, each only
/// when there is something to show, above the sync indicator.
class ProjectAppBarBottom extends StatelessWidget
    implements PreferredSizeWidget {
  /// [textScaler] sizes the progress line, whose text grows with it.
  const new({
    required this.progress,
    required this.textScaler,
    this.tabs,
    this.title,
    this.titleColor,
    super.key,
  });

  /// This fork: the list's title, large in its colour above the rest, as
  /// in MS To Do; the app bar itself then shows none.
  final String? title;
  final Color? titleColor;

  static const _titleSize = 22.0;
  static const _titleLineHeight = 1.25;
  static const _titleBottom = 8.0;

  double get _titleHeight => title == null
      ? 0
      : (textScaler.scale(_titleSize) * _titleLineHeight).ceilToDouble() +
            _titleBottom;

  /// Null or without tasks: no progress line, as in a window too short
  /// to spare it ([showsProgressIn]).
  final ProjectProgress? progress;
  final TextScaler textScaler;
  final Widget? tabs;

  static const _tabsHeight = 48.0;

  /// A phone in landscape keeps its few lines for the tasks.
  static bool showsProgressIn(BuildContext context) =>
      !WindowLayout.of(context).compactHeight;

  bool get _showsProgress => (progress?.total ?? 0) > 0;

  @override
  Size get preferredSize => Size.fromHeight(
    _titleHeight +
        (_showsProgress ? ProjectProgressLine.heightFor(textScaler) : 0) +
        (tabs == null ? 0 : _tabsHeight) +
        SyncProgressBar.height,
  );

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The tabs' divider, across the app bar like its background.
        DecoratedBox(
          decoration: BoxDecoration(
            border: tabs == null
                ? null
                : Border(
                    bottom: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
          ),
          // Where a list view's rows are, whichever view shows.
          child: ReadableWidth(
            maxWidth: ReadableWidth.list,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title case final title?)
                  SizedBox(
                    height: _titleHeight,
                    child: Padding(
                      // This fork: on the task cards' edge.
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, _titleBottom),
                      child: Semantics(
                        header: true,
                        headingLevel: 1,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontSize: _titleSize,
                                height: _titleLineHeight,
                                fontWeight: FontWeight.w600,
                                color: titleColor,
                              ),
                        ),
                      ),
                    ),
                  ),
                if (progress != null && _showsProgress)
                  SizedBox(
                    height: ProjectProgressLine.heightFor(textScaler),
                    child: ProjectProgressLine(progress: progress),
                  ),
                if (tabs case final tabs?)
                  SizedBox(height: _tabsHeight, child: tabs),
              ],
            ),
          ),
        ),
        const SyncProgressBar(),
      ],
    );
  }
}

/// How many of the project's own tasks are open, not its subprojects'
/// ("12 open").
class ProjectProgressLine extends StatelessWidget {
  const new({required this.progress, super.key});

  final ProjectProgress progress;

  static const _textSize = 12.0;
  static const double _lineHeight = 16 / 12;
  static const _bottomPadding = 12.0;

  static double heightFor(TextScaler textScaler) =>
      (textScaler.scale(_textSize) * _lineHeight).ceilToDouble() +
      _bottomPadding;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (:done, :total) = progress;
    // This fork: how many are open, without the bar, which says little on
    // a list that is used for years.
    final open = total - done;
    return Semantics(
      container: true,
      label: l10n.projectOpenCount(open),
      child: ExcludeSemantics(
        child: Padding(
          // This fork: on the task cards' edge, as the title.
          padding: const EdgeInsets.fromLTRB(8, 0, 8, _bottomPadding),
          child: Text(
            l10n.projectOpenCount(open),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: _textSize,
              height: _lineHeight,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// The project's views as tabs of equal width, scrolling instead when a
/// title would not fit its share.
class ProjectViewTabs extends StatefulWidget {
  const new({
    required this.views,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<ProjectView> views;
  final int selectedId;
  final ValueChanged<int> onSelected;

  @override
  State<ProjectViewTabs> createState() => _ProjectViewTabsState();
}

class _ProjectViewTabsState extends State<ProjectViewTabs>
    with TickerProviderStateMixin {
  late TabController _controller = _newController();

  int get _selectedIndex => math.max(
    widget.views.indexWhere((view) => view.id == widget.selectedId),
    0,
  );

  TabController _newController() => TabController(
    length: widget.views.length,
    initialIndex: _selectedIndex,
    vsync: this,
  );

  @override
  void didUpdateWidget(ProjectViewTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.views.length != widget.views.length) {
      final previous = _controller;
      _controller = _newController();
      // The tab bar lets go of it in this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    } else if (_controller.index != _selectedIndex &&
        !_controller.indexIsChanging) {
      _controller.index = _selectedIndex;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final titles = [for (final view in widget.views) viewTitle(l10n, view)];
    final labelStyle =
        theme.tabBarTheme.labelStyle ?? theme.textTheme.titleSmall;
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double widthOf(String title) {
      final painter = TextPainter(
        text: TextSpan(text: title, style: labelStyle),
        textScaler: textScaler,
        textDirection: direction,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final widest = titles.map(widthOf).fold<double>(0, math.max);
    return Semantics(
      container: true,
      label: l10n.projectViewSwitch,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scrolls =
              widest + kTabLabelPadding.horizontal >
              constraints.maxWidth / titles.length;
          return TabBar(
            controller: _controller,
            isScrollable: scrolls,
            tabAlignment: scrolls ? TabAlignment.start : TabAlignment.fill,
            // ProjectAppBarBottom draws it across the whole app bar.
            dividerColor: Colors.transparent,
            onTap: (index) => widget.onSelected(widget.views[index].id),
            tabs: [for (final title in titles) Tab(text: title)],
          );
        },
      ),
    );
  }
}

/// Above a list view's rows: whether its done tasks show, where the view
/// leaves that to the user, whether its favorites come first, its sort,
/// and whether the tasks not started yet stay out; in one row that scrolls
/// sideways when the chips do not fit.
class ProjectListControls extends StatelessWidget {
  const new({
    required this.sort,
    required this.onSort,
    this.showDone = false,
    this.onShowDoneChanged,
    this.favoritesFirst = false,
    this.onFavoritesFirstChanged,
    this.hideNotStarted = false,
    this.onHideNotStartedChanged,
    this.compact = false,
    super.key,
  });

  final TaskListSort sort;

  /// The sort chip says "Sort", the current sort in its tooltip.
  final bool compact;
  final VoidCallback onSort;
  final bool showDone;

  /// Null hides the chip, for a view whose filter decides.
  final VoidCallback? onShowDoneChanged;
  final bool favoritesFirst;

  /// Null hides the chip.
  final VoidCallback? onFavoritesFirstChanged;
  final bool hideNotStarted;

  /// Null hides the chip.
  final VoidCallback? onHideNotStartedChanged;

  @override
  Widget build(BuildContext context) => _viewControls(
    context,
    sortLabel: sortLabel(context.l10n, sort),
    onSort: onSort,
    showDone: showDone,
    onShowDoneChanged: onShowDoneChanged,
    favoritesFirst: favoritesFirst,
    onFavoritesFirstChanged: onFavoritesFirstChanged,
    hideNotStarted: hideNotStarted,
    onHideNotStartedChanged: onHideNotStartedChanged,
    compact: compact,
  );
}

/// Above a table view's rows: whether its done tasks show, where the view
/// leaves that to the user, its sort and the columns its rows show; in one
/// row that scrolls sideways when the chips do not fit.
class ProjectTableControls extends StatelessWidget {
  const new({
    required this.sortLabel,
    required this.onSort,
    required this.onColumns,
    this.showDone = false,
    this.onShowDoneChanged,
    this.compact = false,
    super.key,
  });

  final String sortLabel;

  /// The sort chip says "Sort", the current sort in its tooltip.
  final bool compact;
  final VoidCallback onSort;
  final VoidCallback onColumns;
  final bool showDone;

  /// Null hides the chip, for a view whose filter decides.
  final VoidCallback? onShowDoneChanged;

  @override
  Widget build(BuildContext context) => _viewControls(
    context,
    sortLabel: sortLabel,
    onSort: onSort,
    onColumns: onColumns,
    showDone: showDone,
    onShowDoneChanged: onShowDoneChanged,
    compact: compact,
  );
}

// The two controls stay two types: under the screen's one key, a switch
// between list and table replaces the chips instead of animating the done
// chip's check.
Widget _viewControls(
  BuildContext context, {
  required String sortLabel,
  required VoidCallback onSort,
  required bool showDone,
  required VoidCallback? onShowDoneChanged,
  VoidCallback? onColumns,
  bool favoritesFirst = false,
  VoidCallback? onFavoritesFirstChanged,
  bool hideNotStarted = false,
  VoidCallback? onHideNotStartedChanged,
  bool compact = false,
}) {
  final l10n = context.l10n;
  // This fork (#78): compact, the chips wrap instead of scrolling sideways.
  return _ChipLine(
    wrap: compact,
    // Scrolled, the chips run to the screen's edges.
    clipBehavior: Clip.none,
    child: Row(
      spacing: 8,
      children: [
        if (onShowDoneChanged != null)
          FilterChip(
            label: Text(l10n.projectShowDoneChip),
            selected: showDone,
            // Compact, the chip's fill says whether it is on.
            showCheckmark: !compact,
            visualDensity: compact ? compactChipDensity : null,
            labelPadding: compact ? compactChipLabelPadding : null,
            onSelected: (_) => onShowDoneChanged(),
          ),
        if (compact)
          ActionChip(
            label: Text(l10n.projectSortChip),
            tooltip: l10n.projectSortCurrent(sortLabel),
            visualDensity: compactChipDensity,
            labelPadding: compactChipLabelPadding,
            onPressed: onSort,
          )
        else
          ActionChip(
            avatar: const Icon(Icons.sort),
            label: Text(sortLabel),
            tooltip: l10n.projectSortCurrent(sortLabel),
            onPressed: onSort,
          ),
        // Compact, the options are ticked in a sheet behind one chip, which
        // shows as selected while one of them is on.
        if (compact &&
            (onFavoritesFirstChanged != null ||
                onHideNotStartedChanged != null))
          FilterChip(
            key: const ValueKey('project-options-chip'),
            label: Text(l10n.projectOptionsChip),
            visualDensity: compactChipDensity,
            labelPadding: compactChipLabelPadding,
            selected: favoritesFirst || hideNotStarted,
            onSelected: (_) => unawaited(
              _chooseOption(
                context,
                favoritesFirst: favoritesFirst,
                onFavoritesFirstChanged: onFavoritesFirstChanged,
                hideNotStarted: hideNotStarted,
                onHideNotStartedChanged: onHideNotStartedChanged,
              ),
            ),
          )
        else ...[
          if (onFavoritesFirstChanged != null)
            FilterChip(
              label: Text(l10n.projectFavoritesFirstChip),
              selected: favoritesFirst,
              onSelected: (_) => onFavoritesFirstChanged(),
            ),
          if (onHideNotStartedChanged != null)
            FilterChip(
              label: Text(l10n.projectHideNotStartedChip),
              selected: hideNotStarted,
              onSelected: (_) => onHideNotStartedChanged(),
            ),
        ],
        if (onColumns != null)
          ActionChip(
            avatar: const Icon(Icons.view_column_outlined),
            label: Text(l10n.projectTableColumns),
            onPressed: onColumns,
          ),
      ],
    ),
  );
}

enum _ListOption { favoritesFirst, hideNotStarted }

/// The compact options chip's sheet: each option checked while on; a tap
/// turns it on or off.
Future<void> _chooseOption(
  BuildContext context, {
  required bool favoritesFirst,
  required VoidCallback? onFavoritesFirstChanged,
  required bool hideNotStarted,
  required VoidCallback? onHideNotStartedChanged,
}) async {
  final l10n = context.l10n;
  final picked = await showOptionSheet<_ListOption>(
    context,
    title: l10n.projectOptionsChip,
    options: [
      if (onFavoritesFirstChanged != null)
        SheetOption(
          value: _ListOption.favoritesFirst,
          label: l10n.projectFavoritesFirstChip,
          selected: favoritesFirst,
        ),
      if (onHideNotStartedChanged != null)
        SheetOption(
          value: _ListOption.hideNotStarted,
          label: l10n.projectHideNotStartedChip,
          selected: hideNotStarted,
        ),
    ],
  );
  switch (picked) {
    case _ListOption.favoritesFirst:
      onFavoritesFirstChanged?.call();
    case _ListOption.hideNotStarted:
      onHideNotStartedChanged?.call();
    case null:
      break;
  }
}

/// This fork (#78): [child]'s chips in one line that scrolls sideways, as
/// upstream, or with [wrap] on as many lines as they need, so that none is
/// cut off at the edge without a hint that the line scrolls.
class _ChipLine extends StatelessWidget {
  const new({
    required this.wrap,
    required this.clipBehavior,
    required this.child,
  });

  final bool wrap;
  final Clip clipBehavior;
  final Row child;

  @override
  Widget build(BuildContext context) => wrap
      ? Wrap(
          spacing: child.spacing,
          children: [
            for (final chip in child.children) CompactChipTarget(child: chip),
          ],
        )
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: clipBehavior,
          child: child,
        );
}

/// The compact chips' density and label padding: text only, as narrow as
/// their tap targets allow.
const compactChipDensity = VisualDensity(horizontal: -4, vertical: -2);
const compactChipLabelPadding = EdgeInsets.symmetric(horizontal: 2);

/// The project's views as a "Views" chip that opens them in a sheet, the
/// one shown checked; where the controls are compact, in place of the
/// tabs.
class ProjectViewsChip extends StatelessWidget {
  const new({
    required this.views,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<ProjectView> views;
  final int selectedId;
  final ValueChanged<int> onSelected;

  Future<void> _choose(BuildContext context) async {
    final picked = await showOptionSheet<int>(
      context,
      title: context.l10n.projectViewsChip,
      options: [
        for (final view in views)
          SheetOption(
            value: view.id,
            label: viewTitle(context.l10n, view),
            selected: view.id == selectedId,
          ),
      ],
    );
    if (picked != null && picked != selectedId) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = views.where((view) => view.id == selectedId).firstOrNull;
    return ActionChip(
      key: const ValueKey('project-views-chip'),
      // Cut short where the chip has little room, as at a large text size.
      label: Text(
        l10n.projectViewsChip,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      visualDensity: compactChipDensity,
      labelPadding: compactChipLabelPadding,
      tooltip: current == null
          ? null
          : l10n.projectViewsCurrent(viewTitle(l10n, current)),
      onPressed: () => unawaited(_choose(context)),
    );
  }
}

/// [controls] scrolling sideways with [viewsChip] fixed at their end, so
/// that another view is always one tap away.
class ControlsWithViewsChip extends StatelessWidget {
  const new({required this.viewsChip, this.controls, super.key});

  final Widget? controls;
  final Widget viewsChip;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      // #78: beside the first line of chips where they wrap.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: switch (controls) {
            final controls? => ClipRect(child: controls),
            null => const SizedBox.shrink(),
          },
        ),
        const SizedBox(width: 8),
        // At most half the row, so that a large text size cuts its label
        // short instead of running over the edge.
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
          // This fork (#24).
          child: CompactChipTarget(child: viewsChip),
        ),
      ],
    ),
  );
}
