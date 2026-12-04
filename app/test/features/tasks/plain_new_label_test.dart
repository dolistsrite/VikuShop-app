import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/core/time/clock_provider.dart';
import 'package:vikunja_mobile/features/tasks/application/color_palette.dart';
import 'package:vikunja_mobile/features/tasks/application/label_search.dart';
import 'package:vikunja_mobile/features/tasks/presentation/create/new_task_sheet.dart';

import '../../helpers/pump_app.dart';
import '../quick_add/presentation/composer_harness.dart';

// This fork (#109): a label made in the new task form's picker is created
// only on Add; until then it shows like any other label.
void main() {
  Future<ComposerHarness> openForm(
    WidgetTester tester, {
    required bool plain,
  }) async {
    final harness = ComposerHarness();
    usePhoneSurface(tester);
    await pumpSignedInApp(
      tester,
      sync: harness.data,
      overrides: [
        clockProvider.overrideWithValue(() => harness.now),
        ...harness.overrides,
      ],
      plainNewLabel: plain,
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(NewTaskSheet), findsOneWidget);
    await tester.tap(find.text(en.newTaskMoreOptions));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.taskEditAddLabel));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, en.labelPickerSearch),
      'Errands',
    );
    await tester.pump();
    await tester.tap(find.text(en.labelPickerCreate('Errands')));
    await tester.pump();
    return harness;
  }

  Finder chipWithText(String text) =>
      find.descendant(of: find.byType(InputChip), matching: find.text(text));

  testWidgets('the picker row and the chip are the name, with a colour', (
    tester,
  ) async {
    final harness = await openForm(tester, plain: true);

    expect(find.text(en.quickAddNewLabel('Errands')), findsNothing);
    final row = find.widgetWithText(CheckboxListTile, 'Errands');
    expect(row, findsOneWidget);
    final dot = tester.widget<Container>(
      find.descendant(
        of: find.descendant(of: row, matching: find.byType(ExcludeSemantics)),
        matching: find.byType(Container),
      ),
    );
    expect((dot.decoration! as BoxDecoration).color, isNotNull);

    await tester.tap(find.text(en.pickerDone));
    await tester.pumpAndSettle();

    expect(chipWithText('Errands'), findsOneWidget);
    expect(find.text(en.quickAddNewLabel('Errands')), findsNothing);
    expect(
      tester
          .widget<InputChip>(find.widgetWithText(InputChip, 'Errands'))
          .backgroundColor,
      isNotNull,
    );
    // Still created on Add only.
    expect(harness.labels.created, isEmpty);
  });

  testWidgets('with the switch off the row and chip say new, as upstream', (
    tester,
  ) async {
    await openForm(tester, plain: false);

    expect(find.text(en.quickAddNewLabel('Errands')), findsOneWidget);
  });

  group('titleLabelColor', () {
    test('is one of the palette, whatever the case, every time', () {
      expect(okabeItoColors, contains(titleLabelColor('Errands')));
      expect(titleLabelColor('Errands'), titleLabelColor('errands'));
      expect(titleLabelColor('Errands'), titleLabelColor('Errands'));
    });

    test('differs between titles over a set of them', () {
      final colors = {
        for (final title in ['Aldi', 'Lidl', 'Rewe', 'Edeka', 'Kaufland'])
          titleLabelColor(title),
      };
      expect(colors.length, greaterThan(1));
    });
  });
}
