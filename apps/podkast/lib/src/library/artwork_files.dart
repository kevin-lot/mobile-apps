/// Where the copies of the artworks are, and how an image is read: from its
/// server, or from a file of the device.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;

import '../data/http_client.dart';
import 'freshness.dart';

/// The same for each copy: the cache library deletes the old file before the
/// download when the extension changes.
const _extension = '.image';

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
    if (uri.isScheme('file')) return _read(File(uri.toFilePath()), headers);
    final request = http.Request('GET', uri)..headers.addAll(headers ?? {});
    return _OnlineImage(
      await _http.send(request),
      uri,
      validTill: _clock().add(MaxAge.onlineArtwork),
    );
  }

  /// Reads [file] before the answer: a file that does not open leaves no
  /// broken copy.
  Future<FileServiceResponse> _read(
    File file,
    Map<String, String>? headers,
  ) async {
    final stat = await file.stat();
    final version = '${stat.size}-${stat.modified.millisecondsSinceEpoch}';
    final known = headers?[HttpHeaders.ifNoneMatchHeader];
    return _DeviceImage(
      eTag: version,
      validTill: _clock().add(MaxAge.device),
      bytes: known == version ? null : await file.readAsBytes(),
    );
  }
}

class _DeviceImage implements FileServiceResponse {
  _DeviceImage({
    required this.eTag,
    required this.validTill,
    required this._bytes,
  });

  @override
  final String eTag;

  @override
  final DateTime validTill;

  /// Null: the copy has this version.
  final Uint8List? _bytes;

  @override
  Stream<List<int>> get content => Stream.value(_bytes ?? const []);

  @override
  int? get contentLength => _bytes?.length;

  @override
  String get fileExtension => _extension;

  @override
  int get statusCode => _bytes == null ? HttpStatus.notModified : HttpStatus.ok;
}

/// Checked after [MaxAge.onlineArtwork], whatever the server says.
class _OnlineImage extends HttpGetResponse {
  _OnlineImage(this._response, Uri uri, {required this.validTill})
    : super(_response, uri);

  @override
  final DateTime validTill;

  final http.StreamedResponse _response;

  @override
  String get fileExtension => _extension;

  /// A page, as a network with a login gives, is not an image: the copy stays.
  /// Other types can be wrong: some servers send an image as `text/plain`.
  @override
  int get statusCode {
    final type = _response.headers[HttpHeaders.contentTypeHeader] ?? '';
    if (type.startsWith('text/html')) return HttpStatus.unsupportedMediaType;
    return super.statusCode;
  }
}
