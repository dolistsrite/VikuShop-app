import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork: the new task sheet puts the start date, the due date and
/// the priority side by side, each a button that opens its choices,
/// instead of a row of chips for the due date and one for the priority.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides).
final compactNewTaskProvider = Provider<bool>((_) => true);
