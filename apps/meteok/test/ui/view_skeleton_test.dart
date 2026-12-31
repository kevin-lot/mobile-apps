import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/view_skeleton.dart';

void main() {
  Widget skeleton({required bool animations}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: !animations),
        child: const Scaffold(
          body: ViewSkeleton(
            shape: GraphShape.bars,
          ),
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    );
  }

  testWidgets(
    'the graph moves while the data loads',
    (tester) async {
      await tester.pumpWidget(skeleton(animations: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      expect(
        find.bySemanticsLabel('Loading'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'without animations, it does not move',
    (tester) async {
      await tester.pumpWidget(skeleton(animations: false));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
