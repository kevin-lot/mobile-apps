import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/texts.dart';

void main() {
  for (final (tap, answer) in [
    ('Delete', true),
    ('Cancel', false),
    (null, false),
  ]) {
    testWidgets(
      '${tap ?? 'a tap out of the dialog'}: $answer',
      (tester) async {
        late BuildContext page;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                page = context;
                return const Scaffold();
              },
            ),
            localizationsDelegates: sharedTextsDelegates,
          ),
        );
        final sure = confirm(
          page,
          action: 'Delete',
          text: 'It does not come back.',
          title: 'Delete it?',
        );
        await tester.pumpAndSettle();
        expect(find.text('Delete it?'), findsOneWidget);

        await switch (tap) {
          final text? => tester.tap(find.text(text)),
          null => tester.tapAt(Offset.zero),
        };
        await tester.pumpAndSettle();
        expect(await sure, answer);
        expect(find.text('Delete it?'), findsNothing);
      },
    );
  }
}
