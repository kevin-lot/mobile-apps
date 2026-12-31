/// The client of the tiles of the rain: it does not hide a lost connection.
library;

import 'package:http/http.dart' as http;

import 'source_failure.dart';

/// For a closed [http.ClientException], flutter_map shows a transparent tile,
/// as dry weather, and no error. So this client gives another error.
class RainTileClient extends http.BaseClient {
  RainTileClient(this._client);

  final http.Client _client;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } on http.ClientException catch (error) {
      // flutter_map knows a lost tile only as an exception.
      // ignore: hardening/throw_only_error
      throw _visible(error);
    }
    return http.StreamedResponse(
      // The connection can also close in the middle of the image.
      response.stream.handleError(
        // As above: the stream of a tile has no other way.
        // ignore: hardening/throw_only_error
        (Object error) => throw _visible(error),
        test: (error) => error is http.ClientException,
      ),
      response.statusCode,
      contentLength: response.contentLength,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
      request: response.request,
    );
  }

  /// A tile that left the map is not a problem: flutter_map stops it.
  Object _visible(Object error) {
    return error is http.RequestAbortedException ? error : SourceUnreachable('$error');
  }
}
