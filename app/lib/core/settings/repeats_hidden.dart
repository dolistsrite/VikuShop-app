import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#108): the app offers no repeats. The forms, the edit page,
/// the details and the quick add (its help included) leave them out, and
/// a phrase like "every week" stays text. The repeat of a task on the
/// server is left as it is and goes back unchanged with every update; such
/// a task still moves on when it is done. On in the app; the upstream tests
/// switch it off (test/helpers/pump_app.dart, appOverrides).
final repeatsHiddenProvider = Provider<bool>((_) => true);

/// Reads [repeatsHiddenProvider]; false without a ProviderScope, as in a
/// bare widget test.
bool repeatsHiddenIn(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(repeatsHiddenProvider);
}
