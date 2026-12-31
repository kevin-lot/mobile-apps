/// The next queued episode, fetched before its turn: see [NextPreloader].
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../data/audio_fetch.dart';
import '../data/source_failure.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import '../models/podcast_episode.dart';

/// Fetches the next queued episode before its turn, so the queue goes on
/// without network. Keeps two files: the current and the next.
class NextPreloader {
  NextPreloader({
    required this.directory,
    http.Client? httpClient,
  }) : _http = httpClient ?? newHttpClient();

  /// Episodes whose fetch failed: streamed, not fetched again.
  final _failed = <PodcastEpisode>{};

  final Directory directory;

  /// The fetch that the queue needs.
  AudioFetch? _fetch;

  final http.Client _http;

  Future<void>? _pending;

  /// The episode being fetched, if any.
  PodcastEpisode? get fetching {
    return _fetch?.item;
  }

  /// The fetch in progress, if any: tests wait for it.
  @visibleForTesting
  Future<void>? get pending {
    return _pending;
  }

  /// Stops the fetch in progress (the queue changed): its file is not
  /// kept, and it can be fetched again later.
  void cancel() {
    _fetch?.stop();
    _fetch = null;
  }

  /// The fetched file of [item], when whole.
  AudioUrl? fileFor(PodcastEpisode item) {
    final file = _fileOf(item);
    return file.existsSync() ? AudioUrl(file.uri) : null;
  }

  /// Fetches [next], unless done, on its way, or failed. Deletes the files of
  /// other episodes than [next] and [keep].
  void prepare(
    PodcastEpisode next, {
    PodcastEpisode? keep,
  }) {
    if (next == fetching || _failed.contains(next)) return;
    if (fileFor(next) != null) return;
    cancel();
    final fetch = AudioFetch(
      next,
      client: _http,
      directory: directory,
    );
    _fetch = fetch;
    _pending = _fetchFile(fetch, keep: keep);
  }

  /// Deletes every file but [keepPaths], with the `.part` files of cut
  /// fetches.
  Future<void> _deleteOthers({required Set<FilePath> keepPaths}) async {
    if (!directory.existsSync()) return;
    await for (final entry in directory.list()) {
      if (entry is! File || keepPaths.contains(FilePath(entry.path))) continue;
      await entry.deleteIfThere();
    }
  }

  Future<Result<void, SourceFailure>> _fetched(
    AudioFetch fetch,
    File file, {
    required Set<FilePath> keepPaths,
  }) async {
    if (await answerOf(_deleteOthers(keepPaths: keepPaths)) case Err(
      :final failure,
    )) {
      return Err(AnswerNotRead(failure));
    }
    if (await fetch.run() case Err(:final failure)) return Err(failure);
    // Cancelled, or another episode asked for: this one is not needed.
    if (!_isNeeded(fetch)) return const Ok(null);
    final named = await answerOf(fetch.part.rename(file.path));
    return named.mapFailure(AnswerNotRead.new).map((_) {});
  }

  Future<void> _fetchFile(
    AudioFetch fetch, {
    PodcastEpisode? keep,
  }) async {
    final next = fetch.item;
    final file = _fileOf(next);
    try {
      final keepPaths = {
        FilePath(file.path),
        if (keep != null) FilePath(_fileOf(keep).path),
      };
      if (await _fetched(fetch, file, keepPaths: keepPaths) case Err(
        :final failure,
      )) {
        // Streamed then, as without the preloader.
        debugPrint('Next episode not fetched: $failure');
        if (_isNeeded(fetch)) _failed.add(next);
      }
    } finally {
      await fetch.part.deleteIfThere();
      if (_isNeeded(fetch)) _fetch = null;
    }
  }

  File _fileOf(PodcastEpisode item) {
    return File('${directory.path}/${AudioFetch.nameOf(item)}');
  }

  /// Not by its episode: a cancelled fetch can have the one of the next fetch.
  bool _isNeeded(AudioFetch fetch) {
    return identical(_fetch, fetch);
  }
}
