import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork (#111): the form "New task" always shows the description and
/// the labels, not behind "More options". With reminders and repeats
/// hidden nothing is left under "More options", and its button goes. On in
/// the app; the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides).
final newTaskFormAlwaysProvider = Provider<bool>((_) => true);
