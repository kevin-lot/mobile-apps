import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_form.dart';

void main() {
  late List<List<String>> saved;
  late int removed;
  setUp(() {
    saved = [];
    removed = 0;
  });

  Future<void> open(WidgetTester tester, {String? secret}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KeyTile(
            form: () => KeyDialog(
              fields: [
                const KeyField(hidden: false, label: 'Name', value: 'me'),
                KeyField(
                  allowed: RegExp('[a-z]'),
                  label: 'Secret',
                  value: secret,
                ),
              ],
              help: 'Get it at a.example.',
              onRemove: secret == null ? null : () async => removed++,
              onSave: (values) async => saved.add(values),
              title: 'The form',
            ),
            status: 'Not set: no rain',
            title: 'A key',
          ),
        ),
      ),
    );
    expect(find.text('Not set: no rain'), findsOneWidget);
    await tester.tap(find.text('A key'));
    await tester.pumpAndSettle();
  }

  TextField fieldOf(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(TextField, label));

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('Save waits for each field, then gives them in order', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Get it at a.example.'), findsOneWidget);
    expect(find.text('Remove'), findsNothing);
    expect(canSave(tester), isFalse);

    await tester.enterText(find.widgetWithText(TextField, 'Secret'), 'a-1b');
    await tester.pump();
    expect(canSave(tester), isTrue);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // Only the allowed characters.
    expect(saved, [
      ['me', 'ab'],
    ]);
    expect(find.byType(KeyDialog), findsNothing);
  });

  testWidgets('only the hidden field has dots, until Show', (tester) async {
    await open(tester, secret: 'abc');
    expect(fieldOf(tester, 'Name').obscureText, isFalse);
    expect(fieldOf(tester, 'Secret').obscureText, isTrue);
    await tester.tap(find.byTooltip('Show'));
    await tester.pump();
    expect(fieldOf(tester, 'Secret').obscureText, isFalse);
    expect(find.byTooltip('Hide'), findsOneWidget);
  });

  testWidgets('two taps on Save close only the form', (tester) async {
    final saving = Completer<void>();
    late BuildContext page;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('The first page'))),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (context) {
            page = context;
            return const Scaffold(body: Text('The page'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final form = KeyDialog(
      fields: const [KeyField(label: 'Secret', value: 'abc')],
      help: 'Get it at a.example.',
      onRemove: null,
      onSave: (_) => saving.future,
      title: 'The form',
    );
    unawaited(form.show(page));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'));
    saving.complete();
    await tester.pumpAndSettle();
    expect(find.byType(KeyDialog), findsNothing);
    expect(find.text('The page'), findsOneWidget);
  });

  testWidgets('Remove a key that is set; Cancel does nothing', (tester) async {
    await open(tester, secret: 'abc');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(removed, 0);

    await tester.tap(find.text('A key'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(removed, 1);
    expect(saved, isEmpty);
    expect(find.byType(KeyDialog), findsNothing);
  });
}
