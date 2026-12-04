import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork (#66): the menu of a list offers "Complete expired", which
/// ticks off the open tasks and subtasks whose end date has passed. On in
/// the app; the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides), as their menus list only upstream's items.
final completeExpiredProvider = Provider<bool>((_) => true);
