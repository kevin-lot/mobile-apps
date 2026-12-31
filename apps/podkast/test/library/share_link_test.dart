import 'dart:convert';
import 'dart:io' show zlib;
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/share_link.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

void main() {
  final french = _podcast(
    feed: 'https://rf.net/a?b=1&c=2',
    title: 'Les pieds sur « terre »',
  );

  test(
    'a link gives back the titles and the feeds, in the same order',
    () {
      final read = valueOf(
        readShareLink(
          writeShareLink([french, dartPodcast]),
        ),
      );

      expect(
        [for (final p in read) p.feedUrl],
        [french.feedUrl, dartPodcast.feedUrl],
      );
      expect(
        [for (final p in read) p.title],
        [french.title, dartPodcast.title],
      );
    },
  );

  test(
    'a link has no other data of the podcast',
    () {
      final read = valueOf(
        readShareLink(
          writeShareLink([dartPodcast]),
        ),
      ).single;
      expect(dartPodcast.author, isNotNull);
      expect(read.author, isNull);
    },
  );

  test(
    'a link has only characters that a messaging app keeps',
    () {
      final link = writeShareLink([french, dartPodcast]);
      expect(
        link,
        matches(
          RegExp(
            r'^podkast-dev://import/1/[A-Za-z0-9_-]+$',
          ),
        ),
      );
    },
  );

  test(
    'reads the link in the middle of a message, and one of the official app',
    () {
      final link = writeShareLink([dartPodcast]);
      for (final text in [
        'Look:\n$link\n\nCopy this.',
        '($link)',
        link.replaceFirst('podkast-dev:', 'podkast:'),
      ]) {
        expect(
          valueOf(readShareLink(text)),
          [dartPodcast],
        );
      }
    },
  );

  test(
    'no link',
    () {
      for (final text in ['', 'hello', 'https://example.com/import/1/abc']) {
        expect(
          failureOf(readShareLink(text)),
          isA<NoShareLink>(),
        );
      }
    },
  );

  test(
    'a link of a newer Podkast',
    () {
      expect(
        failureOf(readShareLink('podkast://import/2/abc')),
        isA<LinkTooNew>(),
      );
    },
  );

  test(
    'a cut link never gives only a part of the podcasts',
    () {
      final link = writeShareLink([french, dartPodcast]);
      final start = link.lastIndexOf('/') + 1;
      for (var end = start; end < link.length; end++) {
        final read = readShareLink(link.substring(0, end));
        // The last characters are only a check of the data.
        if (end > link.length - 8 && read is Ok) continue;
        expect(
          failureOf(read),
          isA<LinkDamaged>(),
          reason: '$end',
        );
      }
    },
  );

  test(
    'a damaged link: other data',
    () {
      for (final text in [
        _linkOf('not json'),
        _linkOf('{}'),
        _linkOf('[]'),
        _linkOf('[["Only a title"], 3, null]'),
      ]) {
        expect(
          failureOf(readShareLink(text)),
          isA<LinkDamaged>(),
          reason: text,
        );
      }
    },
  );

  test(
    'a link of many podcasts, inflated in several slices, has them all',
    () {
      final random = Random(7);
      final podcasts = [
        for (var i = 0; i < 300; i++)
          _podcast(
            feed: 'https://example.com/${random.nextInt(1 << 32)}',
            title: 'Show $i',
          ),
      ];
      final link = writeShareLink(podcasts);
      expect(link.length, greaterThan(3000));
      expect(valueOf(readShareLink(link)), podcasts);
    },
  );

  test(
    'a small link that becomes a very long text is refused',
    () {
      final long = _linkOf('["${'a' * 20000000}"]');
      expect(long.length, lessThan(200000));
      expect(
        failureOf(readShareLink(long)),
        isA<LinkDamaged>(),
      );
    },
  );

  test(
    'takes only the feeds of the web, once each',
    () {
      final read = valueOf(
        readShareLink(
          _linkOf(
            jsonEncode(
              [
                ['Folder', 'file:///storage/emulated/0/Podcasts/'],
                ['Script', 'javascript:alert(1)'],
                ['No server', 'https:///feed.xml'],
                [' ', 'https://example.com/dart.xml'],
                ['Again', 'http://EXAMPLE.com/dart.xml/'],
              ],
            ),
          ),
        ),
      );
      expect(read.single.feedUrl, dartPodcast.feedUrl);
      expect(read.single.title, 'example.com');
    },
  );
}

String _linkOf(String text) {
  final data = base64Url.encode(zlib.encode(utf8.encode(text)));
  return 'podkast://import/1/${data.replaceAll('=', '')}';
}

Podcast _podcast({
  required String feed,
  required String title,
}) {
  return Podcast(
    feedUrl: FeedUrl(Uri.parse(feed)),
    title: title,
  );
}
