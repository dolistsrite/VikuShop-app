import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#109): a label made in the label picker of the form "New
/// task", which is created only on Add, shows like any other label: its
/// name without "· new", and a colour. The colour comes from the title
/// (titleLabelColor), and the label is created in it. On in the app; the
/// upstream tests switch it off (test/helpers/pump_app.dart, appOverrides).
final plainNewLabelProvider = Provider<bool>((_) => true);

/// Reads [plainNewLabelProvider]; false without a ProviderScope, as in a
/// bare widget test.
bool plainNewLabelIn(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() ==
      null) {
    return false;
  }
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(plainNewLabelProvider);
}
