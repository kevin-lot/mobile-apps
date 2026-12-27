import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/blinking_target.dart';
import 'package:shared_ui/key_page.dart';
import 'package:shared_ui/texts.dart';

void main() {
  final saved = <List<String>>[];
  setUp(saved.clear);

  /// Two services: the key of the first one is [secret], as the app keeps it.
  Future<ValueNotifier<String?>> open(
    WidgetTester tester, {
    String? secret,
    String? target,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 2000);
    addTearDown(tester.view.reset);
    final kept = ValueNotifier(secret);
    addTearDown(kept.dispose);
    KeySection section(String service, List<KeyField> fields, {String? key}) =>
        KeySection(
          fields: fields,
          gifts: [
            KeyGift(icon: Icons.map, text: 'Of $service', title: 'A map'),
          ],
          loss: 'No more map.',
          onRemove: key == null ? null : () async => kept.value = null,
          onSave: (values) async {
            saved.add(values);
            kept.value = values.last;
          },
          service: service,
          steps: const [
            KeyStep('Sign up', text: 'a.example'),
            KeyStep('Copy the key'),
          ],
          text: 'The source $service.',
          website: Uri.https('a.example', 'signup'),
        );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: sharedTextsDelegates,
        home: ValueListenableBuilder(
          builder: (_, key, _) => KeyPage(
            sections: [
              section('Sun', [
                const KeyField(hidden: false, label: 'Name', value: 'me'),
                KeyField(allowed: RegExp('[a-z]'), label: 'Secret', value: key),
              ], key: key),
              section('Moon', const [KeyField(label: 'Other', value: null)]),
            ],
            target: target,
            text: 'Your own keys.',
            title: 'Keys',
          ),
          valueListenable: kept,
        ),
      ),
    );
    return kept;
  }

  TextField fieldOf(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(TextField, label));

  Finder save(int index) => find.widgetWithText(FilledButton, 'Save').at(index);

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save(0)).enabled;

  /// The calls to the browser, that answers [answer].
  List<MethodCall> browser(WidgetTester tester, {required bool answer}) {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return answer;
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return calls;
  }

  testWidgets('no key: what it gives, the steps with their numbers, the site', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Your own keys.'), findsOneWidget);
    expect(find.text('The source Sun.'), findsOneWidget);
    expect(find.text('Of Sun'), findsOneWidget);
    expect(find.text('Get the key'), findsNWidgets(2));
    expect(find.text('Remove'), findsNothing);
    // The numbers have the grey of the icons, not the color of the app.
    final number = tester.widget<Text>(find.text('1').first);
    final colors = ColorScheme.of(tester.element(find.text('1').first));
    expect(number.style?.color, colors.onSurfaceVariant);
    // The link is at the right of its title, on the same line.
    final title = tester.getRect(find.text('Get the key').first);
    final link = tester.getRect(find.text('Open the website').first);
    expect(link.center.dy, moreOrLessEquals(title.center.dy, epsilon: 1));
    expect(link.left, greaterThan(title.left + 100));
  });

  testWidgets('the link opens the site in the browser', (tester) async {
    await open(tester);
    final calls = browser(tester, answer: true);
    await tester.tap(find.text('Open the website').first);
    await tester.pumpAndSettle();
    expect(calls.single.method, 'launch');
    expect(
      calls.single.arguments,
      containsPair('url', 'https://a.example/signup'),
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('with no browser, a message has the address', (tester) async {
    await open(tester);
    browser(tester, answer: false);
    await tester.tap(find.text('Open the website').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('https://a.example/signup'), findsOneWidget);
  });

  testWidgets('Save when each field has a text, then the steps go', (
    tester,
  ) async {
    await open(tester);
    expect(canSave(tester), isFalse);
    await tester.enterText(find.widgetWithText(TextField, 'Secret'), ' ');
    await tester.pump();
    expect(canSave(tester), isFalse);
    // What the other section has does not change.
    await tester.enterText(find.widgetWithText(TextField, 'Other'), 'draft');
    await tester.enterText(find.widgetWithText(TextField, 'Secret'), 'a1b');
    await tester.pump();
    await tester.tap(save(0));
    await tester.pumpAndSettle();
    expect(saved, [
      ['me', 'ab'],
    ]);
    expect(find.text('Key of Sun saved.'), findsOneWidget);
    expect(find.text('Get the key'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(fieldOf(tester, 'Secret').controller?.text, 'ab');
    expect(fieldOf(tester, 'Other').controller?.text, 'draft');
  });

  testWidgets('only the hidden field has dots, until Show', (tester) async {
    await open(tester, secret: 'abc');
    expect(fieldOf(tester, 'Name').obscureText, isFalse);
    expect(fieldOf(tester, 'Secret').obscureText, isTrue);
    await tester.tap(find.byTooltip('Show').first);
    await tester.pump();
    expect(fieldOf(tester, 'Secret').obscureText, isFalse);
    expect(find.byTooltip('Hide'), findsOneWidget);
  });

  testWidgets('Remove asks first, then empties the field', (tester) async {
    final kept = await open(tester, secret: 'abc');
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove the key of Sun?'), findsOneWidget);
    expect(find.text('No more map.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(kept.value, 'abc');

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(kept.value, isNull);
    expect(fieldOf(tester, 'Secret').controller?.text, isEmpty);
    expect(find.text('Get the key'), findsNWidgets(2));
    expect(saved, isEmpty);
  });

  testWidgets('a refused key: the steps to get a new one show', (tester) async {
    await open(tester, secret: 'old', target: 'Sun');
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Get the key'), findsNWidgets(2));
  });

  testWidgets('only the title of the target blinks', (tester) async {
    await open(tester, target: 'Moon');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BlinkingTarget),
        matching: find.text('Moon'),
      ),
      findsOneWidget,
    );
    expect(find.byType(BlinkingTarget), findsOneWidget);
  });
}
