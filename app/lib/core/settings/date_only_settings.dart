import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_logic/vikunja_logic.dart' show TaskDateKind;

/// This fork (#104): whether the start, end and due dates of a task are
/// asked for and shown as days, without a time. A day's end and due date
/// are stored at 23:59, its start at 00:00, in local time (`dayBoundary`);
/// reminders keep their time, and tasks that carry a time are not migrated:
/// they show the day, and setting the date again gives the day boundary.
/// On in the app; the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides), as they pick and read times.
final dateOnlyInEffectProvider = Provider<bool>((_) => true);

/// Reads [dateOnlyInEffectProvider] where there is no `ref`; false without
/// a ProviderScope, as in a bare widget test.
bool dateOnlyIn(BuildContext context) {
  // Every ProviderScope builds one; containerOf would throw without.
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(dateOnlyInEffectProvider);
}

/// [kind] where task dates have no time, else null: what `dayWithTime` and
/// `pickDateTime` take as `dateOnlyOf`.
TaskDateKind? dateOnlyKind(BuildContext context, TaskDateKind kind) =>
    dateOnlyIn(context) ? kind : null;
