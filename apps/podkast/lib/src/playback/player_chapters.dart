/// The chapters of the episode in the player, from the best of its sources.
/// The order of the sources is in design/podkast/feature/chapters.md.
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../cast/caster.dart';
import '../data/chapters_file.dart';
import '../db/database.dart';
import '../local/folder_failure.dart';
import '../models/addresses.dart';
import '../models/chapter.dart';
import '../models/podcast_episode.dart';
import 'audio_handler.dart' show AudioUriResolver;

/// Reads the chapters of an audio file of the phone.
typedef FileChapterReader =
    Future<Result<List<Chapter>, FolderFailure>> Function(AudioUrl audio);

/// The chapters in an episode's row, from its feed.
extension type const _FeedChapters._(
  ({String? chapters, ChaptersUrl? url}) _value,
) {
  const _FeedChapters({required String? chapters, required ChaptersUrl? url})
    : this._((chapters: chapters, url: url));

  String? get chapters => _value.chapters;

  ChaptersUrl? get url => _value.url;
}

/// The chapters file at [url], for the episode of [key].
extension type const _FileRequest._(
  ({EpisodeKey key, ChaptersUrl url}) _value,
) {
  const _FileRequest({required EpisodeKey key, required ChaptersUrl url})
    : this._((key: key, url: url));

  EpisodeKey get key => _value.key;

  ChaptersUrl get url => _value.url;
}

/// Loads the chapters of each episode that the player loads. The database
/// keeps the chapters of a chapters file: it is downloaded once.
class PlayerChapters {
  PlayerChapters({
    required this._audioUriFor,
    required this._db,
    required this._fetcher,
    required this._readFile,
  });

  final _chapters = ValueNotifier<List<Chapter>>(const []);

  /// Downloads of chapters files in flight: a load that starts meanwhile
  /// shares them.
  final _inFlight = <_FileRequest, Future<List<Chapter>>>{};

  /// The number of the last load: only its result shows.
  var _lastLoad = 0;

  /// Whether the last load was for the Cast speaker.
  var _loadedForSpeaker = false;

  final AudioUriResolver _audioUriFor;

  /// The speaker that plays instead of the phone, if any.
  Caster? _caster;

  /// The episode whose chapters load or show.
  PodcastEpisode? _current;

  final AppDatabase _db;

  /// Changes of the feed chapters of [_current].
  StreamSubscription<_FeedChapters>? _feedChanges;

  final ChaptersFileFetcher _fetcher;
  final FileChapterReader _readFile;

  /// The chapters of the episode in the player, in order. Empty while they
  /// load, and for an episode without chapters.
  ValueListenable<List<Chapter>> get chapters => _chapters;

  bool get _onSpeaker => _caster?.isCasting ?? false;

  /// Loads the chapters of each episode of [nowPlaying]. They load again when
  /// its feed changes them, and when [caster] starts or stops.
  void follow(ValueListenable<PodcastEpisode?> nowPlaying, {Caster? caster}) {
    _caster = caster;
    void changed() => _show(nowPlaying.value);
    nowPlaying.addListener(changed);
    caster?.addListener(_onCaster);
    changed();
  }

  /// The chapters of [item]. The file that plays comes first: its chapters
  /// match it, also with ads inserted by the server.
  Future<List<Chapter>> load(PodcastEpisode item) async {
    final source = _audioUriFor(item);
    // A speaker streams from the server: the file can have other ads.
    if (source.isOnDevice && !_onSpeaker) {
      switch (await _readFile(source)) {
        case Err(:final failure):
          debugPrint('Chapters of the file of ${item.episode.title}: $failure');
        case Ok(value: final inFile):
          if (inFile.isNotEmpty) return inFile;
      }
    }
    // The row has the last read of the feed; [item] can be older.
    final row = await _row(item);
    final url = row == null
        ? item.episode.chaptersUrl
        : ChaptersUrl.tryParse(row.chaptersUrl);
    if (url != null) {
      final fromUrl = await _chaptersFile(item, row, url);
      if (fromUrl.isNotEmpty) return fromUrl;
    }
    return row == null ? item.episode.chapters : decodeChapters(row.chapters);
  }

  /// The chapters of the file at [url], stored or downloaded. A failure or
  /// an empty file is not stored: the next play tries again.
  Future<List<Chapter>> _chaptersFile(
    PodcastEpisode item,
    EpisodeRow? row,
    ChaptersUrl url,
  ) async {
    if (row?.fetchedChapters case final stored?
        when row?.chaptersUrl == '$url') {
      return decodeChapters(stored);
    }
    final request = _FileRequest(key: item.key, url: url);
    // A block body: `remove` returns this very future, and `whenComplete`
    // would wait for it, forever.
    return _inFlight[request] ??= _download(item, request).whenComplete(() {
      _inFlight.remove(request);
    });
  }

  /// Downloads the chapters file of [request], and stores its chapters in the
  /// row of the episode.
  Future<List<Chapter>> _download(
    PodcastEpisode item,
    _FileRequest request,
  ) async {
    final _FileRequest(:key, :url) = request;
    final List<Chapter> chapters;
    switch (await _fetcher.fetchChapters(url)) {
      case Err(:final failure):
        debugPrint('Chapters of ${item.episode.title}: $failure');
        return const [];
      case Ok(:final value):
        chapters = value;
    }
    if (chapters.isEmpty) return chapters;
    // Only while the feed still gives this file.
    await (_db.update(_db.episodes)..where(
          (e) => e.episodeKey.equals(key.value) & e.chaptersUrl.equals('$url'),
        ))
        .write(
          EpisodesCompanion(fetchedChapters: Value(encodeChapters(chapters))),
        );
    return chapters;
  }

  /// The feed chapters of [item]'s row, on each change.
  Stream<_FeedChapters> _feedChapters(PodcastEpisode item) {
    final episodes = _db.episodes;
    final key = item.key;
    return (_db.selectOnly(episodes)
          ..addColumns([episodes.chapters, episodes.chaptersUrl])
          ..where(episodes.episodeKey.equals(key.value)))
        .watchSingleOrNull()
        .map(
          (row) => _FeedChapters(
            chapters: row?.read(episodes.chapters),
            url: ChaptersUrl.tryParse(row?.read(episodes.chaptersUrl)),
          ),
        )
        .distinct();
  }

  /// Shows the chapters of [item], unless a later load started meanwhile.
  Future<void> _loadAs(int number, PodcastEpisode item) async {
    final chapters = await load(item);
    if (number == _lastLoad) _chapters.value = chapters;
  }

  void _onCaster() {
    final item = _current;
    if (item == null || _onSpeaker == _loadedForSpeaker) return;
    _reload(item);
  }

  void _reload(PodcastEpisode item) {
    final number = ++_lastLoad;
    _loadedForSpeaker = _onSpeaker;
    unawaited(_loadAs(number, item));
  }

  Future<EpisodeRow?> _row(PodcastEpisode item) {
    final key = item.key;
    return (_db.select(
      _db.episodes,
    )..where((e) => e.episodeKey.equals(key.value))).getSingleOrNull();
  }

  void _show(PodcastEpisode? item) {
    if (item == _current) return;
    _current = item;
    _chapters.value = const [];
    unawaited(_feedChanges?.cancel());
    _feedChanges = null;
    if (item == null) {
      // A load in flight is for an episode gone.
      _lastLoad++;
      return;
    }
    // The first value is the row as [load] reads it: only later ones count.
    _feedChanges = _feedChapters(item)
        .skip(1)
        .listen(
          (_) => _reload(item),
          onError: (Object e) => debugPrint('Chapters of the feed: $e'),
        );
    _reload(item);
  }
}
