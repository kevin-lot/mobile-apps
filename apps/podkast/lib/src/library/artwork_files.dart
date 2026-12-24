/// Where the copies of the artworks are, and how an image is read: from its
/// server, from a file of the app, or from the podcasts folder.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:shared_app/providers.dart';
import 'package:shared_http/http_client.dart';

import '../local/folder_access.dart';
import 'freshness.dart';

/// The same for each copy: the cache library deletes the old file before the
/// download when the extension changes.
const _extension = '.image';

/// Reads an image for its copy. A file answers as a server does: with a
/// version, and 304 when the copy has this version.
class ArtworkSource extends FileService {
  ArtworkSource({
    DateTime Function()? clock,
    http.Client? httpClient,
    this._folder = const AndroidFolderAccess(),
  }) : _clock = clock ?? DateTime.now,
       _http = httpClient ?? newHttpClient();

  final DateTime Function() _clock;
  final FolderAccess _folder;
  final http.Client _http;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse(url);
    final known = headers?[HttpHeaders.ifNoneMatchHeader];
    if (uri.isScheme('file')) {
      return _ofDevice(await _readFile(File(uri.toFilePath()), known));
    }
    if (uri.isScheme('content')) {
      final image = await _folder.readImage(uri, known: known);
      return _ofDevice(valueOrThrow(image));
    }
    final request = http.Request('GET', uri)..headers.addAll(headers ?? {});
    return _OnlineImage(
      await _http.send(request),
      uri,
      validTill: _clock().add(MaxAge.onlineArtwork),
    );
  }

  /// The image is read before the answer: one that does not open leaves no
  /// broken copy.
  FileServiceResponse _ofDevice(FolderImageRead image) => _DeviceImage(
    eTag: image.version,
    validTill: _clock().add(MaxAge.device),
    bytes: image.bytes,
  );

  Future<FolderImageRead> _readFile(File file, String? known) async {
    final stat = await file.stat();
    final version = '${stat.size}-${stat.modified.millisecondsSinceEpoch}';
    return FolderImageRead(
      bytes: known == version ? null : await file.readAsBytes(),
      version: version,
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

/// The copies on the disk: the covers show at once, and offline.
BaseCacheManager artworkCopies() => CacheManager(
  Config(
    'podkastArtwork',
    fileService: ArtworkSource(),
    maxNrOfCacheObjects: 300,
    stalePeriod: const Duration(days: 30),
  ),
);
