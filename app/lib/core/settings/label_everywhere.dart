import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork (#103): a search for a label (`*Aldi`) shows the tasks with
/// the label "Überall" ("Everywhere") too: what is wanted everywhere, not
/// only at one shop. On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides).
final labelEverywhereProvider = Provider<bool>((_) => true);
