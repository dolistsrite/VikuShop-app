import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_logic/vikunja_logic.dart';

typedef SubtaskParser = List<IndentedLine> Function(
  String text, {
  QuickAddMagicMode mode,
});

final quickAddLineBreaks = RegExp(r'\r\n|\r|\n');

/// The tasks a quick-add text stands for, one per line with text, each
/// with the line it is a subtask of. A single line is taken as typed;
/// several go through [parse], which strips the indentation and list
/// markers and makes a line indented deeper than the one before a subtask
/// (`parseSubtasksViaIndention`).
List<IndentedLine> quickAddTaskLines(
  String text, {
  QuickAddMagicMode mode = QuickAddMagicMode.vikunja,
  SubtaskParser parse = parseSubtasksViaIndention,
}) {
  final lines = [
    for (final line in text.split(quickAddLineBreaks))
      if (line.trim().isNotEmpty) line,
  ];
  if (lines.length < 2) {
    return [for (final line in lines) IndentedLine(text: line)];
  }
  return parse(text, mode: mode);
}

/// The titles of [quickAddTaskLines], one per task.
List<String> splitQuickAddLines(
  String text, {
  QuickAddMagicMode mode = QuickAddMagicMode.vikunja,
  SubtaskParser parse = parseSubtasksViaIndention,
}) => [
  for (final line in quickAddTaskLines(text, mode: mode, parse: parse))
    line.text,
];

/// This fork, with one level of subtasks: [parseSubtasksViaIndention] with
/// every line indented deeper than one level a subtask of its top-level
/// line instead of a subtask's subtask, see [oneSubtaskLevelLines].
List<IndentedLine> parseSubtasksOneLevel(
  String text, {
  QuickAddMagicMode mode = QuickAddMagicMode.vikunja,
}) => oneSubtaskLevelLines(parseSubtasksViaIndention(text, mode: mode));

/// This fork: [lines] with each subtask under its top-level line, in the
/// project it took from its own parent.
List<IndentedLine> oneSubtaskLevelLines(List<IndentedLine> lines) {
  int top(int index) {
    var at = index;
    var up = lines[at].parentIndex;
    while (up != null) {
      at = up;
      up = lines[at].parentIndex;
    }
    return at;
  }

  return List.unmodifiable([
    for (final (index, line) in lines.indexed)
      switch (line.parentIndex) {
        null => line,
        _ => IndentedLine(
          text: line.text,
          parentIndex: top(index),
          inheritedProject: line.inheritedProject,
        ),
      },
  ]);
}
