import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_language/app_language.dart';
import 'package:shared_ui/language_tile.dart';
import 'package:shared_ui/texts.dart';

void main() {
  /// The code that Android keeps. Null: the language of the phone.
  Object? kept;

  setUp(() {
    kept = null;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('shared_language'), (
          call,
        ) async {
          if (call.method == 'choose') kept = call.arguments;
          return kept;
        });
  });

  Widget settings(List<AppLanguage> languages) => MaterialApp(
    home: Scaffold(body: LanguageTile(languages: languages)),
    localizationsDelegates: sharedTextsDelegates,
  );

  testWidgets('one language: no line', (tester) async {
    await tester.pumpWidget(settings([.english]));
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('the language of the phone first, then a choice that stays', (
    tester,
  ) async {
    await tester.pumpWidget(settings([.english, .french]));
    await tester.pumpAndSettle();
    expect(find.text('Language of the phone'), findsOneWidget);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    expect(kept, 'fr');
    expect(find.text('Français'), findsOneWidget);
    // Back to the one of the phone.
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language of the phone'));
    await tester.pumpAndSettle();
    expect(kept, isNull);
    expect(find.text('Language of the phone'), findsOneWidget);
  });

  testWidgets('the choice of the last time shows', (tester) async {
    kept = 'fr';
    await tester.pumpWidget(settings([.english, .french]));
    await tester.pumpAndSettle();
    expect(find.text('Français'), findsOneWidget);
  });

  testWidgets('a tap out of the dialog changes nothing', (tester) async {
    kept = 'fr';
    await tester.pumpWidget(settings([.english, .french]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(kept, 'fr');
    expect(find.text('Français'), findsOneWidget);
  });
}
