import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/swipe_to_remove.dart';

import 'support/screen_alone.dart';

void main() {
  testWidgets(
    'a screen reader removes the row with its action',
    (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var removed = 0;
      await tester.pumpWidget(
        screenAlone(
          Scaffold(
            body: SwipeToRemove(
              label: 'Delete download',
              onRemove: () async => removed++,
              child: const ListTile(title: Text('Episode')),
            ),
          ),
        ),
      );

      final node = tester.getSemantics(find.text('Episode'));
      final action = node.getSemanticsData().customSemanticsActionIds?.single ?? fail('The episode has an action');
      expect(
        CustomSemanticsAction.getAction(action)?.label,
        'Delete download',
      );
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
    },
  );

  testWidgets(
    'a swipe uncovers a grey area with a red icon',
    (tester) async {
      await tester.pumpWidget(
        screenAlone(
          Scaffold(
            body: SwipeToRemove(
              label: 'Delete download',
              onRemove: () async {},
              child: const ListTile(title: Text('Episode')),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(tester.getCenter(find.text('Episode')));
      await gesture.moveBy(const Offset(-200, 0));
      await tester.pump();

      final colors = Theme.of(tester.element(find.text('Episode'))).colorScheme;
      final icon = tester.widget<Icon>(find.byIcon(Icons.remove_circle_outline));
      expect(icon.color, colors.error);
      final area = tester.widget<ColoredBox>(
        find
            .ancestor(
              matching: find.byType(ColoredBox),
              of: find.byIcon(Icons.remove_circle_outline),
            )
            .first,
      );
      expect(
        area.color,
        colors.surfaceContainerHighest,
      );
      await gesture.up();
      await tester.pumpAndSettle();
    },
  );
}
