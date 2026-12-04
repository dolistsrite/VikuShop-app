import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork (#20): a task comes with the labels of its subtasks, so that a
/// subtask's row in the task page has its final height in the first frame
/// instead of growing a frame later when the subtask's own labels arrive.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides).
final subtaskLabelsWithTaskProvider = Provider<bool>((_) => true);
