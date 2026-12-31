/// Where the copies of the artworks are, and how an image is read: from its
/// server, from a file of the app, or from the podcasts folder.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:shared_app/providers.dart';
import 'package:shared_http/http_client.dart';

import '../data/source_failure.dart';
import '../local/folder_access.dart';
import '../models/addresses.dart';
import '../models/versions.dart';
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
    final artwork = ArtworkUrl(Uri.parse(url));
    final known = ImageVersion.tryParse(headers?[HttpHeaders.ifNoneMatchHeader]);
    if (artwork.isInFolder) {
      final image = await _folder.readImage(artwork, known: known);
      return _ofDevice(valueOrThrow(image));
    }
    if (artwork.isOnDevice) {
      return _ofDevice(await _readFile(File.fromUri(artwork.value), known));
    }
    final request = http.Request('GET', artwork.value)..headers.addAll(headers ?? {});
    return _OnlineImage(
      await _http.send(request),
      artwork,
      validTill: _clock().add(MaxAge.onlineArtwork),
    );
  }

  /// The image is read before the answer: one that does not open leaves no
  /// broken copy.
  FileServiceResponse _ofDevice(FolderImageRead image) {
    return _DeviceImage(
      bytes: image.bytes,
      eTag: image.version.value,
      validTill: _clock().add(MaxAge.device),
    );
  }

  Future<FolderImageRead> _readFile(
    File file,
    ImageVersion? known,
  ) async {
    final stat = await file.stat();
    final version = ImageVersion('${stat.size}-${stat.modified.millisecondsSinceEpoch}');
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
  Stream<List<int>> get content {
    return Stream.value(_bytes ?? const []);
  }

  @override
  int? get contentLength {
    return _bytes?.length;
  }

  @override
  String get fileExtension {
    return _extension;
  }

  @override
  int get statusCode {
    return _bytes == null ? HttpStatus.notModified : HttpStatus.ok;
  }
}

/// Checked after [MaxAge.onlineArtwork], whatever the server says.
class _OnlineImage extends HttpGetResponse {
  _OnlineImage(
    this._response,
    ArtworkUrl url, {
    required this.validTill,
  }) : super(_response, url.value);

  @override
  final DateTime validTill;

  final http.StreamedResponse _response;

  @override
  String get fileExtension {
    return _extension;
  }

  /// A page is not an image: the copy stays.
  /// Other types can be wrong: some servers send an image as `text/plain`.
  @override
  int get statusCode {
    if (_response.isWebPage) return HttpStatus.unsupportedMediaType;
    return super.statusCode;
  }
}

/// The copies on the disk: the covers show at once, and offline.
BaseCacheManager artworkCopies() {
  return CacheManager(
    Config(
      'podkastArtwork',
      fileService: ArtworkSource(),
      maxNrOfCacheObjects: 300,
      stalePeriod: const Duration(days: 30),
    ),
  );
}
