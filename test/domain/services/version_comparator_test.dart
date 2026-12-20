import 'package:check_app_version/src/domain/entities/platform_version_config.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/domain/services/version_comparator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VersionComparator.compare', () {
    PlatformVersionConfig config({
      String minVersion = '1.5.0',
      int minBuild = 36,
      String? latestVersion = '1.6.0',
      int? latestBuild = 40,
      bool forceUpdate = false,
    }) {
      return PlatformVersionConfig(
        bundleId: 'com.example.app',
        minRequiredVersion: minVersion,
        minRequiredBuild: minBuild,
        latestVersion: latestVersion,
        latestBuild: latestBuild,
        forceUpdate: forceUpdate,
      );
    }

    test('up to date when equal to latest', () {
      final result = VersionComparator.compare(
        config: config(),
        installedVersion: '1.6.0',
        installedBuild: 40,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
    });

    test('up to date when above latest', () {
      final result = VersionComparator.compare(
        config: config(),
        installedVersion: '1.7.0',
        installedBuild: 42,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
    });

    test('below minimum by build number', () {
      final result = VersionComparator.compare(
        config: config(),
        installedVersion: '1.5.0',
        installedBuild: 30,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
      expect(result.isForceUpdate, isFalse);
    });

    test('below minimum by build with force update', () {
      final result = VersionComparator.compare(
        config: config(forceUpdate: true),
        installedVersion: '1.5.0',
        installedBuild: 30,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
      expect(result.isForceUpdate, isTrue);
    });

    test('below minimum by semver', () {
      final result = VersionComparator.compare(
        config: config(),
        installedVersion: '1.4.0',
        installedBuild: 36,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
    });

    test('below latest (soft update) by build', () {
      final result = VersionComparator.compare(
        config: config(),
        installedVersion: '1.5.0',
        installedBuild: 38,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowLatest);
      expect(result.isForceUpdate, isFalse);
    });

    test('below latest by version', () {
      final result = VersionComparator.compare(
        config: config(latestBuild: null, latestVersion: '2.0.0'),
        installedVersion: '1.5.0',
        installedBuild: 36,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowLatest);
    });

    test('build takes precedence over version for minimum', () {
      // Version is fine but build is below minimum.
      final result = VersionComparator.compare(
        config: config(minVersion: '1.0.0', minBuild: 50),
        installedVersion: '1.5.0',
        installedBuild: 40,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
    });

    test('zero build number is handled', () {
      final result = VersionComparator.compare(
        config: config(minBuild: 0, latestBuild: 0),
        installedVersion: '1.6.0',
        installedBuild: 0,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
    });

    test('no latest fields means no soft update', () {
      final result = VersionComparator.compare(
        config: config(latestVersion: null, latestBuild: null),
        installedVersion: '1.5.0',
        installedBuild: 36,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
    });

    test('multi-segment version comparison', () {
      final result = VersionComparator.compare(
        config: config(minVersion: '1.5.1'),
        installedVersion: '1.5.0',
        installedBuild: 36,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
    });

    test('four-segment version strings', () {
      final result = VersionComparator.compare(
        config: config(
          minVersion: '1.0.0.1',
          minBuild: 0,
          latestVersion: null,
          latestBuild: null,
        ),
        installedVersion: '1.0.0.0',
        installedBuild: 0,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowMinimum);
    });

    test('pre-release suffix on the installed version is ignored', () {
      final result = VersionComparator.compare(
        config: config(
          minVersion: '0.0.0',
          minBuild: 0,
          latestBuild: null,
          latestVersion: '1.2.1',
        ),
        installedVersion: '1.2.3-beta',
        installedBuild: 0,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
    });

    test('suffix on the configured version is ignored', () {
      final result = VersionComparator.compare(
        config: config(
          minVersion: '0.0.0',
          minBuild: 0,
          latestBuild: null,
          latestVersion: '1.2.9-hotfix',
        ),
        installedVersion: '1.2.3',
        installedBuild: 0,
      );
      expect(result.shouldUpdate, isTrue);
      expect(result.reason, UpdateReason.belowLatest);
    });

    test('unknown installed build skips build checks', () {
      final result = VersionComparator.compare(
        config: config(
          minVersion: '1.0.0',
          minBuild: 500,
          latestBuild: 900,
          latestVersion: '1.6.0',
        ),
        installedVersion: '1.6.0',
        installedBuild: null,
      );
      expect(result.shouldUpdate, isFalse);
      expect(result.reason, UpdateReason.upToDate);
      expect(result.installedBuild, 0);
    });

    test('unknown installed build still checks versions', () {
      final result = VersionComparator.compare(
        config: config(forceUpdate: true),
        installedVersion: '1.0.0',
        installedBuild: null,
      );
      expect(result.reason, UpdateReason.belowMinimum);
      expect(result.isForceUpdate, isTrue);
    });

    test('preserves store identifiers', () {
      const cfg = PlatformVersionConfig(
        bundleId: 'com.example.app',
        appStoreId: '123456',
        productId: 'ABC',
        minRequiredVersion: '1.0.0',
        minRequiredBuild: 1,
      );
      final result = VersionComparator.compare(
        config: cfg,
        installedVersion: '1.0.0',
        installedBuild: 1,
      );
      expect(result.appStoreId, '123456');
      expect(result.productId, 'ABC');
    });
  });

  group('VersionComparator.compareVersions', () {
    int cmp(String a, String b) => VersionComparator.compareVersions(a, b);

    test('orders numeric segments numerically, not lexically', () {
      expect(cmp('1.10.0', '1.9.0'), greaterThan(0));
      expect(cmp('2.0', '10.0'), lessThan(0));
    });

    test('treats missing segments as zero', () {
      expect(cmp('1.2', '1.2.0'), 0);
      expect(cmp('1.2', '1.2.0.1'), lessThan(0));
    });

    test('ignores leading v, pre-release tags and build metadata', () {
      expect(cmp('v1.2.3', '1.2.3'), 0);
      expect(cmp('1.2.3-beta.1', '1.2.3'), 0);
      expect(cmp('1.2.3+45', '1.2.3'), 0);
      expect(cmp(' 1.2.3 ', '1.2.3'), 0);
    });

    test('non-numeric versions compare as 0', () {
      expect(cmp('', '0.0.0'), 0);
      expect(cmp('abc', '0.0.1'), lessThan(0));
    });
  });
}
