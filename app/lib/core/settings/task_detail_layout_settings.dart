import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork: the sheet with a task's details opens at its full height
/// instead of two thirds of the screen (Android's sheet), and the new task
/// sheet takes the full height with its form at the top, so that neither
/// moves while it is used. On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides).
final fullHeightTaskDetailProvider = Provider<bool>((_) => true);
