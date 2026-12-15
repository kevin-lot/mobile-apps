/// Saving a whole podcast into the device folder, from its page.
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/podcast/feed_sources.dart';
import 'package:podkast/src/ui/progress_play_button.dart';

import '../support/app_harness.dart';
import '../support/fake_folder.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('podkast_save_'));
  tearDown(() => root.deleteSync(recursive: true));

  /// File I/O only progresses in real time.
  Future<void> settleIo(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  /// [wait]: before each answer of the server, to hold a download.
  Future<void> openSaveDialog(
    WidgetTester tester, {
    Future<void> Function(http.Request request)? wait,
  }) async {
    await pumpApp(
      tester,
      downloadClient: MockClient((request) async {
        await wait?.call(request);
        return http.Response.bytes(List.filled(1024, 7), 200);
      }),
      library: (db) =>
          fakeLibrary(db: db, folder: MemoryFolderPreference(root.path)),
    );
    await openDartWeekly(tester);
    await tester.tap(find.byTooltip('Save to phone'));
    await settleIo(
      tester,
      () => find.byType(AlertDialog).evaluate().isNotEmpty,
    );
  }

  const folder = 'Dart Weekly';
  final saved = find.textContaining('2 episodes saved to');

  testWidgets('asks first, then saves every episode into the folder', (
    tester,
  ) async {
    await openSaveDialog(tester);
    expect(find.textContaining('2 episodes, about'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settleIo(tester, () => saved.evaluate().isNotEmpty);

    expect(saved, findsOneWidget);
    final files = Directory(
      '${root.path}/$folder',
    ).listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
    expect(files, [
      '2026-11-13 - Records and patterns.mp3',
      '2026-11-20 - Null safety deep dive.mp3',
    ]);
  });

  testWidgets('without a folder, it asks for one, then goes on', (
    tester,
  ) async {
    final access = FakeFolderAccess(granted: false);
    await pumpApp(
      tester,
      downloadClient: MockClient(
        (_) async => http.Response.bytes(List.filled(1024, 7), 200),
      ),
      folderAccess: access,
      library: (db) => fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(),
        folderAccess: access,
      ),
    );
    await openDartWeekly(tester);
    final save = find.byTooltip('Save to phone');
    final choose = find.widgetWithText(TextButton, 'Choose folder');

    // The user cancels the screen of Android: nothing happens.
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(choose);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    access.picked = root.path;
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(choose);
    final question = find.textContaining('2 episodes, about');
    await settleIo(tester, () => question.evaluate().isNotEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settleIo(tester, () => saved.evaluate().isNotEmpty);
    expect(Directory('${root.path}/$folder').listSync(), hasLength(2));
  });

  testWidgets('the folder was renamed: it asks again, and downloads nothing', (
    tester,
  ) async {
    final folder = MemoryFolderPreference('${root.path}/Renamed');
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(db: db, folder: folder),
    );
    await openDartWeekly(tester);
    await tester.tap(find.byTooltip('Save to phone'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Choose folder'), findsOneWidget);
  });

  testWidgets('cancelled: nothing saved', (tester) async {
    await openSaveDialog(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(Directory('${root.path}/$folder').existsSync(), isFalse);
  });

  testWidgets('the save button is right of Subscribed, as tall', (
    tester,
  ) async {
    await pumpApp(tester);
    await openDartWeekly(tester);

    final save = find.byTooltip('Save to phone');
    final subscribed = find.widgetWithText(OutlinedButton, 'Subscribed');
    expect(
      tester.getCenter(save).dx,
      greaterThan(tester.getCenter(subscribed).dx),
    );
    expect(
      tester.getCenter(save).dy,
      moreOrLessEquals(tester.getCenter(subscribed).dy),
    );
    expect(
      find.descendant(matching: save, of: find.byType(AppBar)),
      findsNothing,
    );
    // The same height as Subscribed: they read as one row of buttons.
    expect(
      tester.getSize(find.widgetWithIcon(IconButton, Icons.save_alt)).height,
      moreOrLessEquals(tester.getSize(subscribed).height, epsilon: 8),
    );
  });

  testWidgets('no save while episodes are selected: the button is disabled', (
    tester,
  ) async {
    await pumpApp(tester);
    await openDartWeekly(tester);
    IconButton save() =>
        tester.widget(find.widgetWithIcon(IconButton, Icons.save_alt));

    await tester.longPress(find.text('Null safety deep dive'));
    await tester.pumpAndSettle();
    expect(save().onPressed, isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(save().onPressed, isNotNull);
  });

  testWidgets('the save button stays in place when you subscribe', (
    tester,
  ) async {
    await pumpApp(tester);
    await openDartWeekly(tester);
    final save = find.byTooltip('Save to phone');
    final before = tester.getCenter(save);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Subscribe'), findsOneWidget);
    expect(tester.getCenter(save), before);
  });

  testWidgets('with Bold text, the width label is bold too', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester);
    await openDartWeekly(tester);

    // The shown label and the hidden one that sets the width: one weight.
    final labels = tester
        .widgetList<RichText>(
          find.descendant(
            matching: find.byType(RichText),
            of: find.byType(OutlinedButton),
          ),
        )
        .where((t) => t.text.toPlainText() == 'Subscribed');
    expect(labels, hasLength(2));
    for (final label in labels) {
      expect(label.text.style?.fontWeight, FontWeight.bold);
    }
  });

  testWidgets('the progress shows under the save button', (tester) async {
    final hold = Completer<void>();
    await openSaveDialog(tester, wait: (_) => hold.future);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    final saving = find.textContaining('Saving to phone');
    await settleIo(tester, () => saving.evaluate().isNotEmpty);

    // Next to the button that started it, before the rest of the page.
    final bar = find.byType(LinearProgressIndicator);
    expect(
      tester.getTopLeft(saving).dy,
      // The save button is Stop while it saves.
      greaterThan(tester.getBottomLeft(find.byTooltip('Stop saving')).dy),
    );
    expect(
      tester.getBottomLeft(bar).dy,
      lessThan(tester.getTopLeft(find.byType(FeedSources)).dy),
    );

    hold.complete();
    await settleIo(tester, () => saved.evaluate().isNotEmpty);
    expect(saving, findsNothing);
  });

  testWidgets('while it saves, the save button is Stop, in a ring', (
    tester,
  ) async {
    final hold = Completer<void>();
    await openSaveDialog(tester, wait: (_) => hold.future);
    final size = tester.getSize(
      find.ancestor(
        matching: find.byType(IconButton),
        of: find.byTooltip('Save to phone'),
      ),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    final stop = find.byTooltip('Stop saving');
    await settleIo(tester, () => stop.evaluate().isNotEmpty);
    final button = find.ancestor(matching: find.byType(IconButton), of: stop);

    expect(find.byTooltip('Save to phone'), findsNothing);
    // The ring takes the outline's place: the button keeps its size.
    expect(tester.getSize(button), size);
    final ring = tester.widget<ProgressRing>(
      find.descendant(matching: find.byType(ProgressRing), of: button),
    );
    expect(ring.fraction, 0);
    // Stop is on the button only, no more beside the bar.
    expect(find.widgetWithText(TextButton, 'Stop'), findsNothing);

    // Taken at once, though the file being saved goes on.
    await tester.tap(stop);
    await tester.pump();
    final stopping = find.byTooltip('Stopping');
    expect(stopping, findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(matching: find.byType(IconButton), of: stopping),
          )
          .onPressed,
      isNull,
    );
    expect(find.textContaining('Stopping ·'), findsOneWidget);
    final scheme = Theme.of(tester.element(stopping)).colorScheme;
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              matching: find.byIcon(Icons.stop),
              of: find.ancestor(
                matching: find.byType(IconButton),
                of: stopping,
              ),
            ),
          )
          .color,
      scheme.onSurface.withValues(alpha: 0.38),
    );

    hold.complete();
    await settleIo(
      tester,
      () => find.textContaining('Stopped:').evaluate().isNotEmpty,
    );
    expect(find.textContaining('Stopped:'), findsOneWidget);
    expect(find.byTooltip('Save to phone'), findsOneWidget);
  });

  testWidgets('the ring fills as the episodes arrive', (tester) async {
    final second = Completer<void>();
    var audio = 0;
    await openSaveDialog(
      tester,
      // The first episode passes, the second waits.
      wait: (request) async {
        if (!request.url.path.endsWith('.mp3')) return;
        if (++audio > 1) await second.future;
      },
    );
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    final half = find.textContaining('· 1 / 2');
    await settleIo(tester, () => half.evaluate().isNotEmpty);

    final ring = tester.widget<ProgressRing>(
      find.descendant(
        matching: find.byType(ProgressRing),
        of: find.ancestor(
          matching: find.byType(IconButton),
          of: find.byTooltip('Stop saving'),
        ),
      ),
    );
    expect(ring.fraction, 0.5);

    second.complete();
    await settleIo(tester, () => saved.evaluate().isNotEmpty);
  });

  testWidgets('a podcast from the folder: nothing to save', (tester) async {
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(
        db: db,
        scanner: FakeScanner(shows: [localShow]),
      ),
    );
    await tester.tap(find.text('Archive Talk').first);
    await tester.pumpAndSettle();
    expect(find.text('Old episode 2'), findsOneWidget);
    expect(find.byTooltip('Save to phone'), findsNothing);
  });
}
