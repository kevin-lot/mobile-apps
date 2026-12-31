/// Subscriptions as OPML, the list every podcast app reads and writes: see
/// [writeOpml] and [readOpml].
library;

import 'dart:io' show HttpDate;

import 'package:shared_result/result.dart';
import 'package:xml/xml.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';

/// The text is not an OPML document.
final class NotOpml implements Failure {
  const NotOpml(this.message);

  @override
  final String message;

  @override
  String toString() {
    return message;
  }
}

/// The feeds of an OPML document, once each, folders included.
Result<List<Podcast>, NotOpml> readOpml(String text) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(text);
  } on XmlException catch (e) {
    return Err(NotOpml('Invalid XML: ${e.message}'));
  }
  final body = document.getElement('opml')?.getElement('body');
  if (body == null) return const Err(NotOpml('No body'));

  final seen = <FeedUrl>{};
  return Ok([
    for (final outline in body.findAllElements('outline'))
      if (_feedOf(outline) case final podcast? when seen.add(podcast.feedUrl)) podcast,
  ]);
}

/// [podcasts] as an OPML 2.0 document: one `rss` outline per feed, with
/// its title (and site), in the order given.
String writeOpml(
  List<Podcast> podcasts, {
  required DateTime now,
}) {
  final builder = XmlBuilder()..processing('xml', 'version="1.0" encoding="UTF-8"');
  builder.element(
    'opml',
    attributes: {'version': '2.0'},
    nest: () {
      builder.element(
        'head',
        nest: () {
          builder.element('title', nest: 'Podkast subscriptions');
          builder.element(
            'dateCreated',
            nest: HttpDate.format(now),
          );
        },
      );
      builder.element(
        'body',
        nest: () {
          for (final podcast in podcasts) {
            builder.element(
              'outline',
              attributes: {
                'htmlUrl': ?podcast.link?.toString(),
                'text': podcast.title,
                'title': podcast.title,
                'type': 'rss',
                'xmlUrl': podcast.feedUrl.toString(),
              },
            );
          }
        },
      );
    },
  );
  return builder.buildDocument().toXmlString(pretty: true);
}

Podcast? _feedOf(XmlElement outline) {
  final url = FeedUrl.tryParse(outline.getAttribute('xmlUrl')?.trim());
  if (url == null || url.isFolder) return null;
  final title = [outline.getAttribute('title'), outline.getAttribute('text')]
      .map((t) => t?.trim() ?? '')
      .firstWhere(
        (t) => t.isNotEmpty,
        orElse: () => url.value.host,
      );
  final site = outline.getAttribute('htmlUrl')?.trim();
  return Podcast(
    feedUrl: url,
    link: site == null || site.isEmpty ? null : Uri.tryParse(site),
    title: title,
  );
}
