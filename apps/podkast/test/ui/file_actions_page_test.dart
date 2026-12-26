import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/file_actions_page.dart';
import 'package:shared_ui/layout.dart';

void main() {
  FileAction action(String button, VoidCallback onPressed) => FileAction(
    button: button,
    icon: Icons.save_outlined,
    onPressed: onPressed,
    text: 'What it does',
    title: 'Title of $button',
  );

  Widget page({VoidCallback? onFirst, VoidCallback? onSecond}) => MaterialApp(
    home: FileActionsPage(
      fileName: 'list',
      first: action('Write', onFirst ?? () {}),
      inFile: 'Names',
      notInFile: 'Photos',
      purpose: 'A list for your friends.',
      second: action('Read', onSecond ?? () {}),
      title: 'Lists',
    ),
  );

  testWidgets('tells what is in the file and what is not', (tester) async {
    await tester.pumpWidget(page());

    expect(find.text('A list for your friends.'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'In the list'), findsOneWidget);
    expect(find.text('Names'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Not in the list'), findsOneWidget);
    expect(find.text('Photos'), findsOneWidget);
  });

  testWidgets('each button is at the right and runs its action', (
    tester,
  ) async {
    final runs = <String>[];
    await tester.pumpWidget(
      page(onFirst: () => runs.add('Write'), onSecond: () => runs.add('Read')),
    );

    final right =
        tester.getSize(find.byType(FileActionsPage)).width - screenMargin;
    for (final button in [
      find.widgetWithText(FilledButton, 'Write'),
      find.widgetWithText(OutlinedButton, 'Read'),
    ]) {
      expect(tester.getRect(button).right, right);
      await tester.tap(button);
    }
    expect(runs, ['Write', 'Read']);
  });
}
