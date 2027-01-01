import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/row_selection.dart';
import 'package:podkast/src/ui/selection_bar.dart';
import 'package:podkast/src/ui/selection_scaffold.dart';
import 'package:podkast/src/ui/texts.dart';

void main() {
  /// A list of the rows [listed].
  Future<void> pumpRows(
    WidgetTester tester, {
    List<int> listed = const [1, 2, 3, 4, 5, 6],
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SelectionScaffold<int>(
          body: (rowOf) => ListView(
            children: [
              for (final number in listed)
                () {
                  final row = rowOf(number);
                  return ListTile(
                    onLongPress: row.onLongPress,
                    onTap: row.isSelecting ? row.onSelect : null,
                    selected: row.isSelected,
                    title: Text('Row $number'),
                  );
                }(),
            ],
          ),
          listed: listed,
          selectionBar: ({required onEnd, required RowSelection<int> selection}) => SelectionBar(
            actions: const [],
            count: selection.count,
            onEnd: onEnd,
          ),
          titleBar: AppBar(title: const Text('Title')),
        ),
        localizationsDelegates: podkastTextsDelegates,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> longPress(
    WidgetTester tester,
    int number,
  ) async {
    await tester.longPress(find.text('Row $number'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(
    WidgetTester tester,
    int number,
  ) async {
    await tester.tap(find.text('Row $number'));
    await tester.pumpAndSettle();
  }

  List<String> selectedRows(WidgetTester tester) {
    return [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        if (tile.selected)
          if (tile.title case Text(:final data?)) data,
    ];
  }

  testWidgets(
    'a long press starts, a tap adds a row, a second long press selects a range',
    (tester) async {
      await pumpRows(tester);
      await tap(tester, 1);
      expect(find.text('Title'), findsOneWidget);

      await longPress(tester, 1);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('Title'), findsNothing);
      await tap(tester, 3);
      expect(selectedRows(tester), ['Row 1', 'Row 3']);

      await longPress(tester, 5);
      expect(
        selectedRows(tester),
        ['Row 1', 'Row 3', 'Row 4', 'Row 5'],
      );
      expect(find.text('4 selected'), findsOneWidget);
    },
  );

  testWidgets(
    'Back, the cross, or unselecting all ends it',
    (tester) async {
      await pumpRows(tester);
      for (final end in [
        () => tap(tester, 2),
        () => tester.tap(find.byTooltip('End selection')),
        () => tester.binding.handlePopRoute(),
      ]) {
        await longPress(tester, 2);
        expect(find.text('1 selected'), findsOneWidget);

        await end();
        await tester.pumpAndSettle();

        expect(find.text('Title'), findsOneWidget);
        expect(selectedRows(tester), isEmpty);
      }
    },
  );

  testWidgets(
    'a row that leaves the list leaves the selection',
    (tester) async {
      await pumpRows(tester);
      await longPress(tester, 2);
      await tap(tester, 5);
      expect(find.text('2 selected'), findsOneWidget);

      await pumpRows(tester, listed: [1, 2, 3]);

      expect(find.text('1 selected'), findsOneWidget);
      expect(selectedRows(tester), ['Row 2']);
    },
  );
}
