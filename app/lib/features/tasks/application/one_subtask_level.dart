import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether subtasks go one level deep only (this fork): a task that is a
/// subtask itself offers no Add subtask, and without subtasks of its own
/// no Subtasks section; no relation or quick add makes a second level
/// either. The upstream tests add subtasks anywhere.
final oneSubtaskLevelProvider = Provider<bool>((_) => true);
