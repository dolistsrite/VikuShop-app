import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/features/tasks/presentation/relations/relation_row.dart';
import 'package:vikunja_mobile/features/tasks/presentation/task_meta.dart';

import '../../helpers/sample_data.dart';

void main() {
  testWidgets("this fork's subtask rows show the subtask's labels", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(
          body: RelationRow(
            task: sampleTask(
              id: 2,
              title: '1,49 € · 180 g',
              labels: [sampleLabel(id: 1, title: 'Aldi', hexColor: 'ffcc00')],
            ),
            onOpen: () {},
          ),
        ),
      ),
    );

    expect(find.text('1,49 € · 180 g'), findsOneWidget);
    expect(find.widgetWithText(LabelPill, 'Aldi'), findsOneWidget);
  });
}
