import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/blinking_target.dart';
import 'package:shared_ui/key_page.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/texts.dart';

void main() {
  final saved = <List<String>>[];
  setUp(saved.clear);

  /// Two services: the app keeps [secret], the key of the first one.
  Future<ValueNotifier<String?>> open(
    WidgetTester tester, {
    double height = 2000,
    String? secret,
    String? target,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(400, height);
    addTearDown(tester.view.reset);
    final kept = ValueNotifier(secret);
    addTearDown(kept.dispose);
    KeySection section(
      String service,
      List<KeyField> fields, {
      String? key,
    }) {
      return KeySection(
        fields: fields,
        gifts: ['A map of $service'],
        how: ({required website}) => 'Sign up on the $website. Then wait.',
        loss: 'No more map.',
        onRemove: key == null ? null : () async => kept.value = null,
        onSave: (values) async {
          saved.add(values);
          kept.value = values.last;
        },
        service: service,
        website: Uri.https('a.example', 'signup'),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          builder: (_, key, _) => KeyPage(
            sections: [
              section(
                'Sun',
                [
                  const KeyField(hidden: false, label: 'Name'),
                  KeyField(
                    allowed: RegExp('[a-z]'),
                    label: 'Secret',
                  ),
                ],
                key: key,
              ),
              section('Moon', const [KeyField(label: 'Other')]),
            ],
            target: target,
            title: 'Keys',
          ),
          valueListenable: kept,
        ),
        localizationsDelegates: sharedTextsDelegates,
      ),
    );
    return kept;
  }

  TextField fieldOf(
    WidgetTester tester,
    String label,
  ) {
    return tester.widget(find.widgetWithText(TextField, label));
  }

  Finder save(int index) {
    return find.widgetWithText(FilledButton, 'Save').at(index);
  }

  final how = find.textContaining('Then wait.');

  final privacy = find.text('The key stays on this phone, encrypted.');

  bool canSave(WidgetTester tester) {
    return tester.widget<FilledButton>(save(0)).enabled;
  }

  /// The calls to the browser, that answers [answer].
  List<MethodCall> browser(
    WidgetTester tester, {
    required bool answer,
  }) {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        channel,
        (call) async {
          calls.add(call);
          return answer;
        },
      );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return calls;
  }

  testWidgets(
    'no key: what it gives, then how to get one, then the fields',
    (
      tester,
    ) async {
      await open(tester);
      expect(find.text('No key'), findsNWidgets(2));
      expect(find.text('Remove'), findsNothing);
      final tops = [
        for (final text in [
          'Sun',
          'A map of Sun',
          'Sign up on the website of Sun. Then wait.',
          'Secret',
          'The key stays on this phone, encrypted.',
          'Save',
          'Moon',
        ])
          tester.getTopLeft(find.text(text).first).dy,
      ];
      expect(tops, [...tops]..sort());
    },
  );

  testWidgets(
    'the link in the sentence opens the site in the browser',
    (
      tester,
    ) async {
      await open(tester);
      final calls = browser(tester, answer: true);
      await tester.tapOnText(find.textRange.ofSubstring('website of Sun'));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'launch');
      expect(
        calls.single.arguments,
        containsPair('url', 'https://a.example/signup'),
      );
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'with no browser, a message has the address',
    (tester) async {
      await open(tester);
      browser(tester, answer: false);
      await tester.tapOnText(find.textRange.ofSubstring('website of Sun'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('https://a.example/signup'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Save when each field has a text, then only Remove stays',
    (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'me',
      );
      await tester.pump();
      expect(canSave(tester), isFalse);
      await tester.enterText(
        find.widgetWithText(TextField, 'Secret'),
        ' ',
      );
      await tester.pump();
      expect(canSave(tester), isFalse);
      // What the other section has does not change.
      await tester.enterText(
        find.widgetWithText(TextField, 'Other'),
        'draft',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Secret'),
        'a1b',
      );
      await tester.pump();
      await tester.tap(save(0));
      await tester.pumpAndSettle();
      expect(saved, [
        ['me', 'ab'],
      ]);
      expect(
        find.text('Key of Sun saved.'),
        findsOneWidget,
      );
      // What the key gives and Remove stay for this service.
      expect(find.text('Key saved'), findsOneWidget);
      expect(
        find.text('A map of Sun'),
        findsOneWidget,
      );
      expect(find.text('Remove'), findsOneWidget);
      expect(
        find.widgetWithText(TextField, 'Secret'),
        findsNothing,
      );
      // The other service has no key.
      expect(how, findsOneWidget);
      expect(privacy, findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(
        fieldOf(tester, 'Other').controller?.text,
        'draft',
      );
    },
  );

  testWidgets(
    'only the hidden field has dots, until Show',
    (tester) async {
      await open(tester);
      expect(
        fieldOf(tester, 'Name').obscureText,
        isFalse,
      );
      expect(
        fieldOf(tester, 'Secret').obscureText,
        isTrue,
      );
      await tester.tap(find.byTooltip('Show').first);
      await tester.pump();
      expect(
        fieldOf(tester, 'Secret').obscureText,
        isFalse,
      );
      expect(find.byTooltip('Hide'), findsOneWidget);
    },
  );

  testWidgets(
    'Remove asks first, then the empty fields come back',
    (
      tester,
    ) async {
      final kept = await open(tester, secret: 'abc');
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(
        find.text('Remove the key of Sun?'),
        findsOneWidget,
      );
      expect(
        find.text('No more map.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(kept.value, 'abc');

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(kept.value, isNull);
      expect(
        fieldOf(tester, 'Secret').controller?.text,
        isEmpty,
      );
      expect(how, findsNWidgets(2));
      expect(saved, isEmpty);
    },
  );

  testWidgets(
    'a refused key: the page tells how to get a new one',
    (
      tester,
    ) async {
      await open(tester, secret: 'old', target: 'Sun');
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsOneWidget);
      expect(how, findsNWidgets(2));
      expect(privacy, findsOneWidget);
      expect(
        find.widgetWithText(TextField, 'Secret'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'only the target blinks',
    (tester) async {
      await open(tester, target: 'Moon');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          matching: find.text('A map of Moon'),
          of: find.byType(BlinkingTarget),
        ),
        findsOneWidget,
      );
      expect(
        find.byType(BlinkingTarget),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the page scrolls to the title of the target',
    (tester) async {
      await open(tester, height: 500, target: 'Moon');
      await tester.pumpAndSettle();
      expect(
        find.text('Moon').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.text('Sun').hitTestable(),
        findsNothing,
      );
    },
  );

  testWidgets(
    'the state of the key is at the right of the service',
    (
      tester,
    ) async {
      await open(tester, secret: 'abc');
      for (final (service, state) in [('Sun', 'Key saved'), ('Moon', 'No key')]) {
        final title = tester.getRect(find.text(service));
        final text = tester.getRect(find.text(state));
        expect(
          text.center.dy,
          closeTo(title.center.dy, 1),
        );
        expect(text.right, 400 - screenMargin);
      }
      // Only the key that the app has gets a check.
      expect(
        find.byIcon(Icons.check_circle),
        findsOneWidget,
      );
    },
  );
}
