import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/spinning_refresh.dart';

void main() {
  const mark = ColoredBox(color: Colors.teal, key: ValueKey('mark'));

  Future<double> angleAfter(WidgetTester tester, {required bool off}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: off),
          child: const Center(child: MarkLoader(mark: mark)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    final turn = tester.widget<Transform>(
      find
          .ancestor(of: find.byKey(mark.key!), matching: find.byType(Transform))
          .first,
    );
    // The turn of the mark: the angle of its matrix.
    return turn.transform.getRotation().entry(1, 0);
  }

  testWidgets('the mark turns, in a disc of the size of the loader', (
    tester,
  ) async {
    expect(await angleAfter(tester, off: false), isNot(0));
    expect(
      tester.getSize(find.byKey(const ValueKey('mark'))),
      const Size.square(SpinningMark.size),
    );
    expect(SpinningRefresh.size, SpinningMark.size);
  });

  testWidgets('without animations, the mark does not turn', (tester) async {
    expect(await angleAfter(tester, off: true), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
