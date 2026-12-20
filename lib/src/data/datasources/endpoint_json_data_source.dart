import 'package:check_app_version/src/data/datasources/http_json.dart';
import 'package:http/http.dart' as http;

/// Data source that loads raw JSON from an HTTP endpoint.
class EndpointJsonDataSource {
  /// Creates an [EndpointJsonDataSource].
  ///
  /// [url] — the full URL to GET.
  /// [timeout] — request timeout (default 5 s).
  /// [httpClient] — injectable for testing; it is not closed.
  EndpointJsonDataSource({
    required this.url,
    this.timeout = const Duration(seconds: 5),
    http.Client? httpClient,
  }) : _client = httpClient;

  /// The endpoint URL.
  final String url;

  /// HTTP request timeout.
  final Duration timeout;

  final http.Client? _client;

  /// Fetches and decodes the JSON document.
  ///
  /// Throws [VersionCheckHttpException] for non-200 responses and a
  /// [FormatException] if the body is not a JSON object.
  Future<Map<String, dynamic>> load() async {
    final response = await getOk(
      Uri.parse(url),
      timeout: timeout,
      client: _client,
    );
    return decodeJsonObject(
      response.bodyBytes,
      source: 'EndpointJsonDataSource',
    );
  }
}
