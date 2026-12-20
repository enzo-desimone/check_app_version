import 'dart:async';
import 'dart:convert';

import 'package:check_app_version/check_app_version.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _url = 'https://example.com/version.json';
const _ios = UpdatePolicy(platform: SupportedPlatform.ios);

void _installApp({String version = '1.0.0', String buildNumber = '1'}) {
  PackageInfo.setMockInitialValues(
    appName: 'App',
    packageName: 'com.example.app',
    version: version,
    buildNumber: buildNumber,
    buildSignature: '',
  );
}

String _config(Map<String, Object?> ios) => json.encode({
  'platforms': {'ios': ios},
});

MockClient _serving(String body, {int status = 200, void Function()? onCall}) {
  return MockClient((_) async {
    onCall?.call();
    return http.Response.bytes(utf8.encode(body), status);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    CheckAppVersion.clearCache();
    CheckAppVersion.clearSnooze();
    _installApp();
  });

  group('HTTP endpoint source', () {
    test('evaluates a remote config', () async {
      final decision = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: _serving(
          _config({'min_required_version': '2.0.0', 'force_update': true}),
        ),
      );
      expect(decision.reason, UpdateReason.belowMinimum);
      expect(decision.isForceUpdate, isTrue);
    });

    test('non-200 responses are network errors', () async {
      final decision = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: _serving('oops', status: 503),
      );
      expect(decision.reason, UpdateReason.networkError);
      expect(decision.shouldUpdate, isFalse);
    });

    test('invalid JSON is a parse error', () async {
      final decision = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: _serving('<html>'),
      );
      expect(decision.reason, UpdateReason.parseError);
    });

    test('decodes UTF-8 even without a charset header', () async {
      final decision = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: _serving(
          _config({'bundle_id': 'città', 'latest_version': '1.1.0'}),
        ),
      );
      expect(decision.reason, UpdateReason.belowLatest);
    });

    test('a URL with surrounding whitespace is still fetched', () async {
      var calls = 0;
      final decision = await CheckAppVersion.get(
        '  $_url\n',
        policy: _ios,
        httpClient: _serving(
          _config({'latest_version': '1.1.0'}),
          onCall: () => calls++,
        ),
      );
      expect(calls, 1);
      expect(decision.reason, UpdateReason.belowLatest);
    });

    test('concurrent checks of one source share a single request', () async {
      var calls = 0;
      final gate = Completer<void>();
      final client = MockClient((_) async {
        calls++;
        await gate.future;
        return http.Response(_config({'latest_version': '1.1.0'}), 200);
      });

      final first = CheckAppVersion.get(_url, policy: _ios, httpClient: client);
      final second = CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );
      gate.complete();

      final results = await Future.wait([first, second]);
      expect(calls, 1);
      expect(
        results.map((d) => d.reason),
        everyElement(UpdateReason.belowLatest),
      );
    });
  });

  group('cache', () {
    test('cached results keep their reason and are flagged', () async {
      var calls = 0;
      final client = _serving(
        _config({'min_required_version': '2.0.0', 'force_update': true}),
        onCall: () => calls++,
      );

      final first = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );
      final second = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );

      expect(calls, 1);
      expect(first.isCached, isFalse);
      expect(second.isCached, isTrue);
      expect(second.reason, UpdateReason.belowMinimum);
      expect(second.isForceUpdate, isTrue);
    });

    test('errors are not cached', () async {
      var status = 500;
      final client = MockClient(
        (_) async =>
            http.Response(_config({'latest_version': '1.1.0'}), status),
      );

      final failed = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );
      status = 200;
      final recovered = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );

      expect(failed.reason, UpdateReason.networkError);
      expect(recovered.reason, UpdateReason.belowLatest);
    });

    test('invalidateCache(source) forces the next check to fetch', () async {
      var calls = 0;
      final client = _serving(
        _config({'latest_version': '1.1.0'}),
        onCall: () => calls++,
      );

      await CheckAppVersion.get(_url, policy: _ios, httpClient: client);
      CheckAppVersion.invalidateCache(_url);
      final again = await CheckAppVersion.get(
        _url,
        policy: _ios,
        httpClient: client,
      );

      expect(calls, 2);
      expect(again.isCached, isFalse);
    });
  });

  group('installed app info', () {
    test('a non-numeric build number does not force an update', () async {
      _installApp(version: '3.0.0', buildNumber: '3.0.0.7');
      final decision = await CheckAppVersion.get(
        _config({
          'min_required_version': '1.0.0',
          'min_required_build': 5,
          'force_update': true,
        }),
        policy: _ios,
      );
      expect(decision.shouldUpdate, isFalse);
      expect(decision.reason, UpdateReason.upToDate);
    });
  });

  group('lenient remote configs', () {
    test('a numeric app_store_id does not hide a forced update', () async {
      final decision = await CheckAppVersion.get(
        _config({
          'app_store_id': 1234567890,
          'min_required_version': '2.0.0',
          'force_update': true,
        }),
        policy: _ios,
      );
      expect(decision.reason, UpdateReason.belowMinimum);
      expect(decision.isForceUpdate, isTrue);
      expect(decision.appStoreId, '1234567890');
    });

    test('a malformed block of another platform is ignored', () async {
      final decision = await CheckAppVersion.get(
        json.encode({
          'platforms': {
            'web': ['broken'],
            'ios': {'min_required_version': '2.0.0', 'force_update': true},
          },
        }),
        policy: _ios,
      );
      expect(decision.reason, UpdateReason.belowMinimum);
    });
  });

  group('snooze persistence hooks', () {
    test('notifies on changes and restores saved state', () {
      var notifications = 0;
      void listener() => notifications++;
      CheckAppVersion.snoozeChanges.addListener(listener);
      addTearDown(() => CheckAppVersion.snoozeChanges.removeListener(listener));

      CheckAppVersion.snooze(const Duration(days: 3));
      CheckAppVersion.skipVersion('1.6.0');
      expect(notifications, 2);
      expect(CheckAppVersion.snoozedUntil, isNotNull);
      expect(CheckAppVersion.skippedVersions, {'1.6.0'});

      final until = DateTime.now().add(const Duration(hours: 5));
      CheckAppVersion.clearSnooze();
      CheckAppVersion.restoreSnooze(
        snoozedUntil: until,
        skippedVersions: ['1.7.0'],
      );
      expect(CheckAppVersion.snoozedUntil, until);
      expect(CheckAppVersion.isVersionSkipped('1.7.0'), isTrue);
      expect(CheckAppVersion.isVersionSkipped('1.6.0'), isFalse);
    });

    test('an expired restored snooze is not active', () {
      CheckAppVersion.restoreSnooze(
        snoozedUntil: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(CheckAppVersion.isSnoozed, isFalse);
      expect(CheckAppVersion.snoozedUntil, isNull);
    });
  });
}
