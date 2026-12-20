import 'dart:convert';

import 'package:http/http.dart' as http;

/// Thrown when a version source answers with a non-200 HTTP status.
class VersionCheckHttpException implements Exception {
  /// Creates a [VersionCheckHttpException].
  const VersionCheckHttpException(this.statusCode, {this.url});

  /// The HTTP status code returned by the server.
  final int statusCode;

  /// The requested URL.
  final String? url;

  @override
  String toString() =>
      'VersionCheckHttpException: HTTP $statusCode (url: $url)';
}

/// Performs a GET on [uri] and returns the response when it is `200 OK`.
///
/// A client is created (and closed) per call unless [client] is given, in
/// which case the caller keeps ownership of it.
///
/// Throws [VersionCheckHttpException] for any other status code and a
/// `TimeoutException` after [timeout].
Future<http.Response> getOk(
  Uri uri, {
  required Duration timeout,
  http.Client? client,
}) async {
  final effectiveClient = client ?? http.Client();
  try {
    final response = await effectiveClient.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      throw VersionCheckHttpException(response.statusCode, url: '$uri');
    }
    return response;
  } finally {
    if (client == null) effectiveClient.close();
  }
}

/// Decodes [bytes] as UTF-8 JSON (regardless of the `Content-Type`
/// charset, which servers often omit) and returns the top-level object.
///
/// Throws a [FormatException] if the payload is not a JSON object.
Map<String, dynamic> decodeJsonObject(
  List<int> bytes, {
  required String source,
}) {
  var text = utf8.decode(bytes);
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  final decoded = json.decode(text);
  if (decoded is Map<String, dynamic>) return decoded;
  throw FormatException('$source: response is not a JSON object.');
}
