import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/layout/readable_width.dart';

/// This fork: what upstream shows in a sheet from below opens as a page of
/// its own, without a transition on Android; iOS keeps its slide, which
/// carries the swipe back from the screen's edge. On in the app; the
/// upstream tests switch it off (test/helpers/pump_app.dart, appOverrides),
/// so they keep their sheets.
final sheetsAsPagesProvider = Provider<bool>((_) => true);

/// Reads [sheetsAsPagesProvider]; false without a ProviderScope, as in a
/// bare widget test.
bool sheetsAsPages(BuildContext context) {
  // Every ProviderScope builds one; containerOf would throw without.
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(sheetsAsPagesProvider);
}

/// This fork: the content of a sheet on a page of its own, over the tab
/// bar. The content's title row (`SheetTitle`, `PickerHeader`) becomes a
/// [PageHeaderRow] with a back arrow in place of an app bar. The page moves
/// its content above the keyboard itself, and on large windows keeps it at
/// a sheet's readable width.
Future<T?> showSheetPage<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RouteSettings? settings,
}) {
  // Made once: the route may build its page more than once.
  final content = GlobalKey(debugLabel: 'sheet page');
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<T>(
      settings: settings,
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: ReadableWidth(
              maxWidth: ReadableWidth.sheet,
              child: SheetPageScope(
                content: content,
                child: _PageContent(
                  key: content,
                  child: Builder(builder: builder),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Marks the content of [showSheetPage], whose title row then leads with a
/// back arrow.
class SheetPageScope extends InheritedWidget {
  const new({required this.content, required super.child, super.key});

  /// The page's content, whose edge [PageHeaderRow] lines up with.
  final GlobalKey content;

  /// Whether [context] is in the content of a [showSheetPage].
  static bool of(BuildContext context) => maybeOf(context) != null;

  static SheetPageScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetPageScope>();

  @override
  bool updateShouldNotify(SheetPageScope oldWidget) =>
      content != oldWidget.content;
}

/// This fork: the title row of a page from [showSheetPage], the same on
/// every page whatever the content's own padding: [leading] (a back arrow
/// unless given) [leadingInset] from the page's edge, [title] after it at
/// [titleInset], at least 48 dp tall.
///
/// It lines up with the page's content, not with its own parent: a content
/// that puts a fixed header above a `ListView` and a `SheetTitle` inside
/// that list gets its title row at the page's edge as well, but scrolling
/// with the list, under the fixed header. Such a content should put its
/// title into the fixed part (a `PickerHeader`): scrolled under the
/// header, a tap in the row's overhang beside the content's padding would
/// still reach its back arrow.
class PageHeaderRow extends StatelessWidget {
  const new({required this.title, this.leading, super.key});

  static const leadingInset = 4.0;
  static const titleInset = 56.0;

  final Widget title;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: titleInset - leadingInset - 4,
            child: Center(child: leading ?? const BackButton()),
          ),
          const SizedBox(width: 4),
          Flexible(child: title),
        ],
      ),
    );
    final scope = SheetPageScope.maybeOf(context);
    if (scope == null) return row;
    return _AtPageEdge(
      content: scope.content,
      inset: leadingInset,
      textDirection: Directionality.of(context),
      child: row,
    );
  }
}

/// Moves [child] sideways when painted, so that its start is [inset] from
/// the start of [content], whatever padding lies between; taps and screen
/// readers follow it.
class _AtPageEdge extends SingleChildRenderObjectWidget {
  const new({
    required this.content,
    required this.inset,
    required this.textDirection,
    required super.child,
  });

  final GlobalKey content;
  final double inset;
  final TextDirection textDirection;

  @override
  _RenderAtPageEdge createRenderObject(BuildContext context) =>
      _RenderAtPageEdge(content, inset, textDirection);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAtPageEdge renderObject,
  ) => renderObject
    ..content = content
    ..inset = inset
    ..textDirection = textDirection;
}

class _RenderAtPageEdge extends RenderProxyBox {
  new(this._content, this._inset, this._textDirection);

  GlobalKey _content;
  GlobalKey get content => _content;
  set content(GlobalKey value) {
    if (value == _content) return;
    _content = value;
    markNeedsPaint();
  }

  double _inset;
  double get inset => _inset;
  set inset(double value) {
    if (value == _inset) return;
    _inset = value;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsPaint();
  }

  /// How far the child is moved, as worked out at the last paint.
  double _dx = 0;

  /// The page's content, which passes taps beside this box on to it.
  _RenderPageContent? _registry;

  @override
  void detach() {
    _registry?.rows.remove(this);
    _registry = null;
    super.detach();
  }

  /// Where the child must go, from where this box sits in the content; 0
  /// when the content is not laid out.
  double _shift() {
    final content = _content.currentContext?.findRenderObject();
    if (content is! _RenderPageContent || !content.hasSize || !hasSize) {
      return 0;
    }
    if (_registry != content) {
      _registry?.rows.remove(this);
      _registry = content..rows.add(this);
    }
    final origin = MatrixUtils.transformPoint(
      getTransformTo(content),
      Offset.zero,
    );
    return switch (_textDirection) {
      TextDirection.ltr => _inset - origin.dx,
      TextDirection.rtl =>
        content.size.width - _inset - (origin.dx + size.width),
    };
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final dx = _shift();
    if (dx != _dx) {
      _dx = dx;
      // Screen readers read the rects after this frame's paint.
      markNeedsSemanticsUpdate();
    }
    super.paint(context, offset + Offset(_dx, 0));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    // The moved child may stick out of this box.
    final hit = result.addWithPaintOffset(
      offset: Offset(_dx, 0),
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
    if (hit) result.add(BoxHitTestEntry(this, position));
    return hit;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(_dx, 0, 0, 1);
  }
}

/// The content of a page from [showSheetPage]. A title row moved to the
/// page's edge sticks out of the padding its content put around it, where
/// that padding's own hit test would never ask it: a point in that
/// overhang is passed on to the row as well. The usual hit test comes
/// first and stays, so a drag that starts on the row still scrolls the
/// list it is in; the gesture arena decides between them.
class _PageContent extends SingleChildRenderObjectWidget {
  const new({required super.child, super.key});

  @override
  _RenderPageContent createRenderObject(BuildContext context) =>
      _RenderPageContent();
}

class _RenderPageContent extends RenderProxyBox {
  /// The moved title rows in this content, registered at their paint.
  final Set<_RenderAtPageEdge> rows = {};

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    var hit = super.hitTest(result, position: position);
    for (final row in rows) {
      if (!row.attached || !row.hasSize || row._dx == 0) continue;
      final transform = row.getTransformTo(this);
      final inverse = Matrix4.tryInvert(transform);
      if (inverse == null) continue;
      // Inside the row's own box the usual hit test has asked it already.
      if (row.size.contains(MatrixUtils.transformPoint(inverse, position))) {
        continue;
      }
      final forwarded = result.addWithPaintTransform(
        transform: transform,
        position: position,
        hitTest: (result, position) => row.hitTest(result, position: position),
      );
      if (forwarded && !hit) {
        result.add(BoxHitTestEntry(this, position));
        hit = true;
      }
    }
    return hit;
  }
}
