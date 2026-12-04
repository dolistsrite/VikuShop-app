import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#41): the chips of a field (date shortcuts, priority) wrap
/// onto as many lines as they need instead of scrolling sideways in one,
/// where the last ones were cut off without a hint that the line scrolls.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides), as they are about one line.
final chipsWrapProvider = Provider<bool>((_) => true);

/// Reads [chipsWrapProvider]; false without a ProviderScope, as in a bare
/// widget test.
bool chipsWrap(BuildContext context) {
  // Every ProviderScope builds one; containerOf would throw without.
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(chipsWrapProvider);
}
