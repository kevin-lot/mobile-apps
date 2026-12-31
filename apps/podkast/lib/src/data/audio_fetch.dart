/// The audio of an episode, from its server to a file: see [AudioFetch].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../models/byte_size.dart';
import '../models/paths.dart';
import '../models/podcast_episode.dart';
import 'podcast_index_client.dart' show PodcastIndexClient;
import 'size_limits.dart';
import 'source_failure.dart';

/// The bytes that came, and the whole size when the server sent it.
typedef OnBytes = void Function(ByteSize received, ByteSize? total);

/// Fetches the audio of [item] into [part], one time. The caller then moves
/// the file, and deletes what stays.
class AudioFetch {
  AudioFetch(
    this.item, {
    required Directory directory,
    required this._client,
  }) : part = File('${directory.path}/${_nextNumber()}-${nameOf(item)}.part');

  /// Each fetch has its own file: a stopped one of the same episode can still
  /// write.
  static int _count = 0;

  final _stop = Completer<void>();

  final PodcastEpisode item;

  final File part;
  final http.Client _client;

  bool get isStopped {
    return _stop.isCompleted;
  }

  /// One name for each episode. The players need the audio extension.
  static FileName nameOf(PodcastEpisode item) {
    final hash = sha1.convert(utf8.encode(item.key.value));
    final segment = item.episode.audioUrl.value.pathSegments.lastOrNull ?? '';
    final match = RegExp(r'\.([A-Za-z0-9]{2,4})$').firstMatch(segment);
    return FileName('$hash.${match?.group(1)?.toLowerCase() ?? 'mp3'}');
  }

  static int _nextNumber() {
    final number = _count;
    _count++;
    return number;
  }

  /// Ends when the audio is whole in [part], or at once after a [stop]: look
  /// then at [isStopped].
  Future<Result<void, SourceFailure>> run({OnBytes? onBytes}) async {
    if (isStopped) return const Ok(null);
    final request = http.AbortableRequest(
      'GET',
      item.episode.audioUrl.value,
      abortTrigger: _stop.future,
    )..headers['User-Agent'] = PodcastIndexClient.userAgent;
    // The library looks at the abort only once connected.
    final opened = openedOf(_client.send(request));
    await Future.any([opened, _stop.future]);
    if (isStopped) return const Ok(null);
    switch (await opened) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response):
        final written = await answerOf(_write(response, onBytes));
        return written.mapFailure(AnswerNotRead.new);
    }
  }

  /// Closes the connection, also to a silent server.
  void stop() {
    if (!isStopped) _stop.complete();
  }

  Future<void> _write(
    http.StreamedResponse response,
    OnBytes? onBytes,
  ) async {
    await part.parent.create(recursive: true);
    final total = ByteSize.tryParse(response.contentLength);
    var received = ByteSize.zero;
    final sink = part.openWrite();
    final done = Completer<void>();
    final body = response
        .limitedTo(maxAudioBytes.value)
        .listen(
          (chunk) {
            sink.add(chunk);
            received += ByteSize(chunk.length);
            onBytes?.call(received, total);
          },
          cancelOnError: true,
          onDone: done.complete,
          onError: done.completeError,
        );
    try {
      await Future.any([done.future, _stop.future]);
    } finally {
      // Not awaited: a silent server can hold it.
      unawaited(body.cancel());
      await sink.close();
    }
  }
}

extension FileDelete on File {
  /// Deletes this file, that another task can delete first.
  Future<void> deleteIfThere() async {
    try {
      await delete();
    } on PathNotFoundException {
      // Already gone.
    }
  }
}
