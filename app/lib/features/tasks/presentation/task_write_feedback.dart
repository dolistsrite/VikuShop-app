import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/core/repositories/task_repository.dart';

const markedDoneSnackBarDuration = Duration(seconds: 3);

/// This fork (#75): an Undo on the task page, where a change is read
/// before Undo is reached, stays longer than a list's.
const detailUndoSnackBarDuration = Duration(seconds: 8);

/// The done toggle's write with its haptic.
Future<void> writeTaskDone(
  TaskRepository repository,
  Task task, {
  required bool done,
}) {
  unawaited(HapticFeedback.selectionClick());
  return repository.setDone(task.id, done: done);
}

/// The Undo of a done: [task] as it was before, so a repeating task gets
/// its dates back.
Future<void> writeTaskUndo(TaskRepository repository, Task task) {
  unawaited(HapticFeedback.selectionClick());
  return repository.undoDone(task);
}

Future<void> writeTaskFavorite(
  TaskRepository repository,
  Task task, {
  required bool favorite,
}) {
  unawaited(HapticFeedback.selectionClick());
  return repository.setFavorite(task.id, favorite: favorite);
}

/// "Marked as done · Undo" in [messenger], else in the one of [context],
/// replacing a snackbar still up. Completes with how it closed; [onUndo]
/// runs when Undo is tapped. It goes after [duration].
Future<SnackBarClosedReason> showMarkedDoneSnackBar(
  BuildContext context, {
  required VoidCallback onUndo,
  ScaffoldMessengerState? messenger,
  Duration duration = markedDoneSnackBarDuration,
}) => showMarkedDoneSnackBarIn(
  messenger ?? ScaffoldMessenger.of(context),
  l10n: context.l10n,
  persist: MediaQuery.accessibleNavigationOf(context),
  onUndo: onUndo,
  duration: duration,
);

/// [showMarkedDoneSnackBar] without a context, e.g. from a sheet that is
/// going: [persist] under a screen reader.
Future<SnackBarClosedReason> showMarkedDoneSnackBarIn(
  ScaffoldMessengerState messenger, {
  required AppLocalizations l10n,
  required bool persist,
  required VoidCallback onUndo,
  Duration duration = markedDoneSnackBarDuration,
}) {
  messenger.hideCurrentSnackBar();
  final controller = messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.taskMarkedDone),
      duration: duration,
      // With an action a snackbar persists by default; this one goes after
      // its duration, except under a screen reader, whose user needs the
      // time to reach Undo.
      persist: persist,
      action: SnackBarAction(label: l10n.undo, onPressed: onUndo),
    ),
  );
  return controller.closed;
}
