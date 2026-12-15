import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/swipe_to_remove.dart';

void main() {
  testWidgets('a screen reader removes the row with its action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var removed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipeToRemove(
            label: 'Delete download',
            onRemove: () async => removed++,
            child: const ListTile(title: Text('Episode')),
          ),
        ),
      ),
    );

    final node = tester.getSemantics(find.text('Episode'));
    final action = node.getSemanticsData().customSemanticsActionIds!.single;
    expect(CustomSemanticsAction.getAction(action)!.label, 'Delete download');
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        arguments: action,
        nodeId: node.id,
        type: SemanticsAction.customAction,
        viewId: tester.view.viewId,
      ),
    );
    await tester.pumpAndSettle();

    expect(removed, 1);
    handle.dispose();
  });
}
