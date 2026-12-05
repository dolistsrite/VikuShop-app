import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/layout/readable_sheet.dart';
import 'package:vikunja_mobile/app/widgets/sheet_title.dart';

final class SheetOption<T> {
  const new({
    required this.value,
    required this.label,
    this.selected = false,
    this.destructive = false,
    this.subtitle,
    this.subtitleSemanticsLabel,
    this.enabled = true,
    this.leading,
  });

  final T value;

  /// This fork: a widget before the label, such as a priority's chevrons.
  final Widget? leading;
  final String label;
  final bool selected;

  /// Shown greyed out and not picked on a tap; [subtitle] says why.
  final bool enabled;

  /// In the error colour, such as Remove below a list of permissions.
  final bool destructive;

  /// A second line under [label], such as the date a shortcut stands for.
  final String? subtitle;

  /// How screen readers hear [subtitle]; null reads it as written.
  final String? subtitleSemanticsLabel;
}

/// One choice out of [options] over the page, the current one checked;
/// null when dismissed. This fork shows them in a dialog that appears at
/// once, on every platform.
Future<T?> showOptionSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
}) {
  // This fork shows the choices at once in a dialog over the page, on
  // every platform, instead of a sheet that slides up.
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: sheetBarrierLabel(context),
    barrierColor: Colors.black54,
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: _OptionList(
          title: title,
          options: options,
          scrollController: null,
        ),
      ),
    ),
  );
}

class _OptionList<T extends Object> extends StatelessWidget {
  const new({
    required this.title,
    required this.options,
    required this.scrollController,
  });

  final String title;
  final List<SheetOption<T>> options;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      controller: scrollController,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: options.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SheetTitle(title),
          );
        }
        final option = options[index - 1];
        final subtitle = option.subtitle;
        return ListTile(
          title: Text(
            option.label,
            style: option.destructive
                ? TextStyle(color: theme.colorScheme.error)
                : null,
          ),
          subtitle: subtitle == null
              ? null
              : Text(subtitle, semanticsLabel: option.subtitleSemanticsLabel),
          leading: option.leading,
          selected: option.selected,
          enabled: option.enabled,
          trailing: option.selected ? const Icon(Icons.check) : null,
          onTap: () => Navigator.of(context).pop(option.value),
        );
      },
    );
  }
}
