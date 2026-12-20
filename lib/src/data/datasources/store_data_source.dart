import 'dart:convert';

import 'package:check_app_version/src/data/datasources/http_json.dart';
import 'package:check_app_version/src/domain/entities/json_readers.dart';
import 'package:check_app_version/src/domain/entities/supported_platform.dart';
import 'package:http/http.dart' as http;

/// Zero-backend data source that queries official public app stores
/// (Apple App Store / macOS App Store via iTunes Search API, and
/// Google Play Store for Android) and synthesizes a normalized
/// version configuration map.
///
/// Limitations worth knowing:
/// - Google Play has no public API: the version is scraped from the store
///   page HTML and may stop working if Google changes its markup (the
///   check then returns a parse error instead of a wrong result).
/// - Stores publish a new version before every user can download it
///   (staged rollouts, review propagation). With [forceUpdate] `true`
///   users may be blocked on a version they cannot install yet.
class StoreDataSource {
  /// Creates a [StoreDataSource].
  StoreDataSource({
    required this.platform,
    required this.bundleId,
    this.appStoreId,
    this.countryCode = 'us',
    this.forceUpdate = false,
    this.timeout = const Duration(seconds: 5),
    http.Client? httpClient,
  }) : _client = httpClient;

  /// Target platform to query.
  final SupportedPlatform platform;

  /// Application bundle ID (iOS/macOS) or package name (Android).
  final String bundleId;

  /// Optional Apple App Store numeric track ID.
  final String? appStoreId;

  /// Two-letter ISO country code for store lookup (defaults to `'us'`).
  final String countryCode;

  /// Whether updates found on the store should be treated as mandatory.
  ///
  /// When `true`, the store's published version is mapped to
  /// `min_required_version` with `force_update: true`.
  /// When `false` (default), it is mapped to `latest_version` (soft update).
  final bool forceUpdate;

  /// HTTP request timeout.
  final Duration timeout;

  final http.Client? _client;

  /// Queries the appropriate store and returns a standard `VersionInfo`
  /// JSON map compatible with `VersionInfo.fromJson`.
  ///
  /// Platforms without a supported store, and apps that the store does
  /// not know, yield an empty `platforms` map (→ `platformUnsupported`).
  Future<Map<String, dynamic>> load() async {
    return switch (platform) {
      SupportedPlatform.ios || SupportedPlatform.macos => _loadFromAppleStore(),
      SupportedPlatform.android => _loadFromPlayStore(),
      _ => Future.value(_emptyResult()),
    };
  }

  Future<Map<String, dynamic>> _loadFromAppleStore() async {
    final trackId = appStoreId?.trim();
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      if (trackId != null && trackId.isNotEmpty)
        'id': trackId
      else
        'bundleId': bundleId,
      'country': countryCode,
      if (platform == SupportedPlatform.macos) 'entity': 'macSoftware',
    });

    final response = await getOk(uri, timeout: timeout, client: _client);
    final decoded = decodeJsonObject(
      response.bodyBytes,
      source: 'StoreDataSource (iTunes)',
    );

    final results = decoded['results'];
    final first = results is List && results.isNotEmpty
        ? readMap(results.first)
        : null;
    if (first == null) return _emptyResult();

    final storeVersion = readString(first['version'])?.trim();
    if (storeVersion == null || storeVersion.isEmpty) {
      throw const FormatException(
        'StoreDataSource: missing version in iTunes lookup result.',
      );
    }

    return _buildNormalizedJson(
      storeVersion: storeVersion,
      resolvedAppStoreId: readString(first['trackId']) ?? trackId,
    );
  }

  Future<Map<String, dynamic>> _loadFromPlayStore() async {
    final uri = Uri.https('play.google.com', '/store/apps/details', {
      'id': bundleId,
      'hl': 'en',
      'gl': countryCode,
    });

    final response = await getOk(uri, timeout: timeout, client: _client);
    final html = utf8.decode(response.bodyBytes, allowMalformed: true);
    final storeVersion = extractPlayStoreVersion(html);
    if (storeVersion == null || storeVersion.isEmpty) {
      throw const FormatException(
        'StoreDataSource: could not extract version from Google Play page.',
      );
    }

    return _buildNormalizedJson(storeVersion: storeVersion);
  }

  static final List<RegExp> _playStoreVersionPatterns = [
    RegExp(r'\[\[\["(\d+(?:\.\d+)+[a-zA-Z0-9._-]*)"\]\]'),
    RegExp(r'"softwareVersion"\s*:\s*"(\d+(?:\.\d+)+[^"]*)"'),
    RegExp(r'Current Version.*?>(\d+(?:\.\d+)+[^<]*)<', dotAll: true),
  ];

  /// Extracts the version string from Google Play Store HTML content.
  static String? extractPlayStoreVersion(String html) {
    for (final regex in _playStoreVersionPatterns) {
      final candidate = regex.firstMatch(html)?.group(1)?.trim();
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }
    return null;
  }

  Map<String, dynamic> _emptyResult() => <String, dynamic>{
    'app_id': bundleId,
    'platforms': <String, dynamic>{},
  };

  Map<String, dynamic> _buildNormalizedJson({
    required String storeVersion,
    String? resolvedAppStoreId,
  }) {
    return <String, dynamic>{
      'app_id': bundleId,
      'config_version': 1,
      'platforms': <String, dynamic>{
        platform.name: <String, dynamic>{
          'bundle_id': bundleId,
          'app_store_id': ?resolvedAppStoreId,
          'min_required_version': forceUpdate ? storeVersion : '0.0.0',
          'min_required_build': 0,
          'latest_version': storeVersion,
          'force_update': forceUpdate,
        },
      },
    };
  }
}
