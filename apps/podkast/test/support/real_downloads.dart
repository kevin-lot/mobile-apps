/// Downloads of Dart Weekly into the folder of `realFolder`, in real time.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:shared_testing/support/real_time_tester.dart';

import 'app_harness.dart';
import 'fakes.dart';

/// A server that serves 1 KB of audio.
final okServer = MockClient((_) async => http.Response.bytes(List.filled(1024, 7), 200));

/// Downloads [episode] of Dart Weekly.
Future<void> download(
  WidgetTester tester,
  TestApp app,
  Episode episode,
) async {
  var finished = false;
  await tester.runAsync(() async {
    unawaited(app.downloads.download(PodcastEpisode(dartPodcast, episode)).whenComplete(() => finished = true));
  });
  await tester.waitUntil('the download ends', () => finished);
  await tester.pumpAndSettle();
}

File nullSafetyFile(TestApp app) {
  return File('${app.root}/Dart Weekly/2026-11-20 - Null safety deep dive.mp3');
}

File recordsFile(TestApp app) {
  return File('${app.root}/Dart Weekly/2026-11-13 - Records and patterns.mp3');
}

/// The "Undo" message goes away, then [file].
Future<void> waitForDelete(
  WidgetTester tester,
  File file,
) async {
  expect(
    find.text('1 episode deleted'),
    findsOneWidget,
  );
  expect(file.existsSync(), isTrue);
  await tester.pump(const Duration(seconds: 5));
  await tester.waitUntil(
    'the file is deleted',
    () => !file.existsSync(),
  );
  await tester.pumpAndSettle();
  expect(
    find.text('1 episode deleted'),
    findsNothing,
  );
}
