/// Where the copies of the artworks are, and how an image is read: from its
/// server, or from a file of the device.
library;

import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;

import '../data/http_client.dart';
import 'freshness.dart';

/// The copies on the disk: the covers show at once, and offline.
BaseCacheManager artworkCopies() => CacheManager(
  Config(
    'podkastArtwork',
    fileService: ArtworkSource(),
    maxNrOfCacheObjects: 300,
    stalePeriod: const Duration(days: 30),
  ),
);

/// Reads an image for its copy. A file answers as a server does: with a
/// version, and 304 when the copy has this version.
class ArtworkSource extends FileService {
  ArtworkSource({DateTime Function()? clock, http.Client? httpClient})
    : _clock = clock ?? DateTime.now,
      _http = httpClient ?? newHttpClient();

  final DateTime Function() _clock;
  final http.Client _http;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse(url);
    if (uri.isScheme('file')) {
      final file = File(uri.toFilePath());
      return _DeviceImage(
        file,
        await file.stat(),
        known: headers?[HttpHeaders.ifNoneMatchHeader],
        validTill: _clock().add(MaxAge.device),
      );
    }
    final request = http.Request('GET', uri)..headers.addAll(headers ?? {});
    return _OnlineImage(
      await _http.send(request),
      uri,
      validTill: _clock().add(MaxAge.onlineArtwork),
    );
  }
}

class _DeviceImage implements FileServiceResponse {
  _DeviceImage(
    this._file,
    this._stat, {
    required this.validTill,
    required this._known,
  });

  @override
  final DateTime validTill;

  final File _file;

  /// The version of the copy.
  final String? _known;

  final FileStat _stat;

  @override
  Stream<List<int>> get content => _file.openRead();

  @override
  int? get contentLength => _stat.size;

  @override
  String get eTag => '${_stat.size}-${_stat.modified.millisecondsSinceEpoch}';

  @override
  String get fileExtension => '.image';

  @override
  int get statusCode => switch (_stat.type) {
    FileSystemEntityType.notFound => HttpStatus.notFound,
    _ when _known == eTag => HttpStatus.notModified,
    _ => HttpStatus.ok,
  };
}

/// Checked after [MaxAge.onlineArtwork], whatever the server says.
class _OnlineImage extends HttpGetResponse {
  _OnlineImage(super._response, super._uri, {required this.validTill});

  @override
  final DateTime validTill;
}
