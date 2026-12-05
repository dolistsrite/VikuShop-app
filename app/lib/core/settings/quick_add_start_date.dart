import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#143): in the quick add of tasks and subtasks a date without
/// a marker is the start date, not the due date; `S`, `D` or `E` right
/// before a date mark its start, due or end date (`S9.12.`, `D9.12.26`,
/// `Etomorrow`). On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides).
final quickAddStartDateProvider = Provider<bool>((_) => true);

/// Reads [quickAddStartDateProvider]; false without a ProviderScope, as in
/// a bare widget test.
bool quickAddStartDateIn(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(quickAddStartDateProvider);
}
