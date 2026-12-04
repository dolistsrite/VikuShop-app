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
/// bar. The content's title row (`SheetTitle`, `PickerHeader`) gets a back
/// arrow in place of an app bar. The page moves its content above the
/// keyboard itself, and on large windows keeps it at a sheet's readable
/// width.
Future<T?> showSheetPage<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RouteSettings? settings,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<T>(
    settings: settings,
    builder: (context) => Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: ReadableWidth(
            maxWidth: ReadableWidth.sheet,
            child: SheetPageScope(child: Builder(builder: builder)),
          ),
        ),
      ),
    ),
  ),
);

/// Marks the content of [showSheetPage], whose title row then leads with a
/// back arrow.
class SheetPageScope extends InheritedWidget {
  const new({required super.child, super.key});

  /// Whether [context] is in the content of a [showSheetPage].
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetPageScope>() != null;

  @override
  bool updateShouldNotify(SheetPageScope oldWidget) => false;
}
