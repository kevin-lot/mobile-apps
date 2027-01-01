import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/texts.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget message,
  ) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: message),
        localizationsDelegates: sharedTextsDelegates,
      ),
    );
  }

  testWidgets(
    'tells what failed, and tries again',
    (tester) async {
      var tries = 0;
      await pump(
        tester,
        ContentMessage.failed(
          onRetry: () => tries++,
          text: 'Can’t load it.',
        ),
      );
      expect(
        find.text('Can’t load it.'),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.cloud_off),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      expect(tries, 1);
    },
  );

  testWidgets(
    'in the middle, with no button when nothing can help',
    (
      tester,
    ) async {
      await pump(
        tester,
        const ContentMessage(icon: Icons.search_off, text: 'No town.'),
      );
      expect(
        tester.getCenter(find.text('No town.')).dx,
        400,
      );
      expect(
        tester.getTopLeft(find.byIcon(Icons.search_off)).dy,
        closeTo(
          600 - tester.getBottomLeft(find.text('No town.')).dy,
          1,
        ),
      );
      expect(
        find.byType(TryAgainButton),
        findsNothing,
      );
    },
  );

  testWidgets(
    'in a scroll view: in the middle of the place that is left',
    (tester) async {
      await pump(
        tester,
        const CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: 200)),
            SliverContentMessage(
              ContentMessage(
                icon: Icons.search_off,
                text: 'No town.',
              ),
            ),
          ],
        ),
      );
      expect(
        tester.getTopLeft(find.byIcon(Icons.search_off)).dy - 200,
        closeTo(
          600 - tester.getBottomLeft(find.text('No town.')).dy,
          1,
        ),
      );
    },
  );

  testWidgets(
    'a place too low: it scrolls to the button',
    (tester) async {
      var tries = 0;
      await pump(
        tester,
        Align(
          alignment: .topCenter,
          child: SizedBox(
            height: 80,
            child: ContentMessage.failed(
              onRetry: () => tries++,
              text: 'Can’t load it.',
            ),
          ),
        ),
      );
      await tester.ensureVisible(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      expect(tries, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
