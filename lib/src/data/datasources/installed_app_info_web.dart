import 'dart:js_interop';

import 'package:check_app_version/src/data/datasources/http_json.dart';
import 'package:check_app_version/src/data/datasources/installed_app_info.dart';
import 'package:check_app_version/src/domain/entities/json_readers.dart';

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external String? get baseURI;
}

/// Reads the installed application version on Web and WASM
/// (`dart.library.js_interop`) without importing `dart:io`.
///
/// Fetches the `version.json` that `flutter build web` writes next to
/// `index.html`. The URL is resolved against the document base URI
/// (`<base href>`), not the current page URL, so it also works on nested
/// routes with path URL strategy and on apps served from a sub-folder.
///
/// Throws when the file can't be fetched or has no version, so the check
/// reports an error instead of comparing against a made-up `0.0.0`.
Future<InstalledAppInfo> getInstalledAppInfo() async {
  final base = Uri.parse(_document.baseURI ?? Uri.base.toString());
  final uri = base
      .resolve('version.json')
      .replace(
        queryParameters: {
          'cachebuster': '${DateTime.now().millisecondsSinceEpoch}',
        },
      );

  final response = await getOk(uri, timeout: const Duration(seconds: 5));
  final json = decodeJsonObject(response.bodyBytes, source: 'version.json');

  final version = readString(json['version'])?.trim() ?? '';
  if (version.isEmpty) {
    throw const FormatException('version.json does not contain "version".');
  }

  return InstalledAppInfo(
    version: version,
    buildNumber: readString(json['build_number']) ?? '',
    packageName: readString(json['package_name']) ?? '',
  );
}
