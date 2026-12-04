import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#105): the app shows and sets no reminders. The details,
/// the forms, the notification settings and the quick add leave them out,
/// no reminder notification is planned, and a due date change does not ask
/// about reminders falling together. The reminders on the server are left
/// as they are and go back unchanged with every update. On in the app; the
/// upstream tests switch it off (test/helpers/pump_app.dart, appOverrides).
final remindersHiddenProvider = Provider<bool>((_) => true);

/// Reads [remindersHiddenProvider]; false without a ProviderScope, as in a
/// bare widget test.
bool remindersHiddenIn(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(remindersHiddenProvider);
}
