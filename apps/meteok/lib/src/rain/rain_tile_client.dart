/// The client of the tiles of the rain: it does not hide a lost connection.
library;

import 'package:http/http.dart' as http;

import 'source_error.dart';

/// flutter_map shows a transparent tile, and no error, when the server closes
/// the connection: it would look like dry weather. It knows this problem by
/// its [http.ClientException], so this client gives another error.
class RainTileClient extends http.BaseClient {
  RainTileClient(this._client);

  final http.Client _client;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } on http.ClientException catch (error) {
      throw _visible(error);
    }
    return http.StreamedResponse(
      // The connection can also close in the middle of the image.
      response.stream.handleError(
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
  Object _visible(Object error) =>
      error is http.RequestAbortedException ? error : const SourceUnreachable();
}
