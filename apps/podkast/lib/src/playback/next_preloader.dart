/// The next queued episode, fetched before its turn: see [NextPreloader].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../data/podcast_index_client.dart' show PodcastIndexClient;
import '../data/size_limits.dart';
import '../data/source_failure.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import '../models/podcast_episode.dart';

/// Fetches the next queued episode before its turn, so the queue goes on
/// without network. Keeps two files: the current and the next.
class NextPreloader {
  NextPreloader({required this.directory, http.Client? httpClient})
    : _http = httpClient ?? newHttpClient();

  /// Episodes whose fetch failed: streamed, not fetched again.
  final _failed = <PodcastEpisode>{};

  final Directory directory;
  Future<void>? _fetch;

  /// The episode being fetched, and its end.
  PodcastEpisode? _fetching;

  final http.Client _http;

  /// Stops the fetch of [_fetching] at once: closes its connection.
  void Function()? _stop;

  /// The episode being fetched, if any.
  PodcastEpisode? get fetching => _fetching;

  /// The fetch in progress, if any: tests wait for it.
  @visibleForTesting
  Future<void>? get pending => _fetch;

  /// Stops the fetch in progress (the queue changed): its file is not
  /// kept, and it can be fetched again later.
  void cancel() {
    _fetching = null;
    final stop = _stop;
    _stop = null;
    stop?.call();
  }

  /// The fetched file of [item], when whole.
  AudioUrl? fileFor(PodcastEpisode item) {
    final file = _fileOf(item);
    return file.existsSync() ? AudioUrl(file.uri) : null;
  }

  /// Fetches [next], unless done, on its way, or failed. Deletes the files of
  /// other episodes than [next] and [keep].
  void prepare(PodcastEpisode next, {PodcastEpisode? keep}) {
    if (next == _fetching || _failed.contains(next)) return;
    if (fileFor(next) != null) return;
    cancel();
    _fetching = next;
    _fetch = _fetchFile(next, keep: keep);
  }

  /// Deletes [file], which another fetch may have deleted first.
  Future<void> _deleteIfThere(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Already gone.
    }
  }

  /// Deletes every file but [keepPaths], with `.part` files of cut fetches. An
  /// older fetch still running then fails to rename, and is not kept.
  Future<void> _deleteOthers({required Set<FilePath> keepPaths}) async {
    if (!directory.existsSync()) return;
    await for (final entry in directory.list()) {
      if (entry is! File || keepPaths.contains(FilePath(entry.path))) continue;
      await _deleteIfThere(entry);
    }
  }

  Future<Result<void, SourceFailure>> _fetched(
    PodcastEpisode next,
    File part,
    File file, {
    required Set<FilePath> keepPaths,
  }) async {
    if (await answerOf(_makeRoom(part, keepPaths)) case Err(:final failure)) {
      return Err(AnswerNotRead(failure));
    }
    final request = http.Request('GET', next.episode.audioUrl.value)
      ..headers['User-Agent'] = PodcastIndexClient.userAgent;
    switch (await openedOf(_http.send(request))) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response):
        final written = await answerOf(_write(response, next, part, file));
        return written.mapFailure(AnswerNotRead.new);
    }
  }

  Future<void> _fetchFile(PodcastEpisode next, {PodcastEpisode? keep}) async {
    final file = _fileOf(next);
    final part = File('${file.path}.part');
    try {
      final keepPaths = {
        FilePath(file.path),
        if (keep != null) FilePath(_fileOf(keep).path),
      };
      if (await _fetched(next, part, file, keepPaths: keepPaths) case Err(
        :final failure,
      )) {
        // Streamed then, as without the preloader.
        debugPrint('Next episode not fetched: $failure');
        if (_fetching == next) _failed.add(next);
      }
    } finally {
      await _deleteIfThere(part);
      if (_fetching == next) {
        _fetching = null;
        _stop = null;
      }
    }
  }

  Future<void> _makeRoom(File part, Set<FilePath> keepPaths) async {
    await _deleteOthers(keepPaths: keepPaths);
    await part.parent.create(recursive: true);
  }

  /// One name per episode; the audio extension is kept for the players.
  File _fileOf(PodcastEpisode item) {
    final key = item.key;
    final hash = sha1.convert(utf8.encode(key.value)).toString();
    final segment = item.episode.audioUrl.value.pathSegments.lastOrNull ?? '';
    final match = RegExp(r'\.([A-Za-z0-9]{2,4})$').firstMatch(segment);
    final extension = match?.group(1)?.toLowerCase() ?? 'mp3';
    return File('${directory.path}/$hash.$extension');
  }

  /// Writes the body of [response] into [part], then names it [file], unless
  /// [cancel] stops it.
  Future<void> _write(
    http.StreamedResponse response,
    PodcastEpisode next,
    File part,
    File file,
  ) async {
    final sink = part.openWrite();
    final done = Completer<void>();
    final body = response
        .limitedTo(maxAudioBytes.value)
        .listen(
          sink.add,
          cancelOnError: true,
          onDone: done.complete,
          onError: done.completeError,
        );
    // Cancelled while connecting.
    if (_fetching != next) {
      await body.cancel();
      return await sink.close();
    }
    _stop = () {
      unawaited(body.cancel());
      if (!done.isCompleted) done.complete();
    };
    try {
      await done.future;
    } finally {
      await sink.close();
    }
    // Cancelled, or another episode asked for: this one is not needed.
    if (_fetching == next) await part.rename(file.path);
  }
}
