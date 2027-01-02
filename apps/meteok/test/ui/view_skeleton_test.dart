import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/view_skeleton.dart';
import 'package:shared_testing/test_phone.dart';

void main() {
  Widget skeleton() {
    return MaterialApp(
      home: const Scaffold(
        body: ViewSkeleton(
          shape: GraphShape.bars,
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    );
  }

  testWidgets(
    'the graph moves while the data loads',
    (tester) async {
      phone.animations = true;
      await tester.pumpWidget(skeleton());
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
      phone.animations = false;
      await tester.pumpWidget(skeleton());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
