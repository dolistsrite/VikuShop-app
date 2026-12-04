import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/layout/sheet_page.dart';

/// A sheet's title, its level-1 heading, in the same size in every sheet.
///
/// This fork: on a page of its own ([SheetPageScope]) it leads with a back
/// arrow, unless [withBack] is false, as in a `PickerHeader`, which has its
/// own.
class SheetTitle extends StatelessWidget {
  const new(this.text, {this.withBack = true, super.key});

  final String text;
  final bool withBack;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      headingLevel: 1,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
    if (!withBack || !SheetPageScope.of(context)) return title;
    return Row(
      children: [
        const BackButton(),
        const SizedBox(width: 4),
        Expanded(child: title),
      ],
    );
  }
}
