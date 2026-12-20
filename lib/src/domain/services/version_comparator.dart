import 'package:check_app_version/src/domain/entities/platform_version_config.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';

/// Pure, stateless service that compares the installed version / build
/// against a [PlatformVersionConfig].
///
/// **Comparison strategy (deterministic precedence)**:
///
/// 1. If the installed build is known and below
///    `config.minRequiredBuild` → `belowMinimum`.
/// 2. Else if the installed version is below
///    `config.minRequiredVersion` → `belowMinimum`.
/// 3. If latest fields are present and the installed version/build is
///    below them → `belowLatest` (soft update).
/// 4. Otherwise → `upToDate`.
///
/// When `config.forceUpdate` is `true` **and** the decision is
/// `belowMinimum`, `isForceUpdate` is set.
///
/// An unknown installed build (`null`, e.g. a non-numeric
/// `CFBundleVersion`) skips the build checks instead of being treated as
/// build `0`, which would wrongly force everyone to update.
class VersionComparator {
  const VersionComparator._();

  static final RegExp _numericCore = RegExp(r'^\d+(?:\.\d+)*');

  /// Compares the installed app version against the remote [config] and
  /// returns an [UpdateDecision].
  static UpdateDecision compare({
    required PlatformVersionConfig config,
    required String installedVersion,
    required int? installedBuild,
  }) {
    final base = UpdateDecision(
      shouldUpdate: false,
      isForceUpdate: false,
      reason: UpdateReason.upToDate,
      installedVersion: installedVersion,
      installedBuild: installedBuild ?? 0,
      requiredMinVersion: config.minRequiredVersion,
      requiredMinBuild: config.minRequiredBuild,
      latestVersion: config.latestVersion,
      latestBuild: config.latestBuild,
      appStoreId: config.appStoreId,
      productId: config.productId,
    );

    final isBelowMinimum =
        (installedBuild != null && installedBuild < config.minRequiredBuild) ||
        compareVersions(installedVersion, config.minRequiredVersion) < 0;
    if (isBelowMinimum) {
      return base.copyWith(
        shouldUpdate: true,
        isForceUpdate: config.forceUpdate,
        reason: UpdateReason.belowMinimum,
      );
    }

    final latestBuild = config.latestBuild;
    final latestVersion = config.latestVersion;
    final isBelowLatest =
        (installedBuild != null &&
            latestBuild != null &&
            installedBuild < latestBuild) ||
        (latestVersion != null &&
            compareVersions(installedVersion, latestVersion) < 0);
    if (isBelowLatest) {
      return base.copyWith(
        shouldUpdate: true,
        reason: UpdateReason.belowLatest,
      );
    }

    return base;
  }

  /// Compares two version strings by their numeric core.
  ///
  /// Returns a negative number if [a] < [b], zero if they are equal and a
  /// positive number if [a] > [b].
  ///
  /// Only the leading dot-separated numbers are compared: a leading `v`,
  /// pre-release tags and build metadata are ignored, so `v1.2.3`,
  /// `1.2.3-beta.1` and `1.2.3+45` all compare equal to `1.2.3`. Missing
  /// segments count as `0` (`1.2` equals `1.2.0`), and any number of
  /// segments is supported (`1.2.3.4`).
  static int compareVersions(String a, String b) {
    final aParts = _numericSegments(a);
    final bParts = _numericSegments(b);
    final length = aParts.length > bParts.length
        ? aParts.length
        : bParts.length;

    for (var i = 0; i < length; i++) {
      final av = i < aParts.length ? aParts[i] : 0;
      final bv = i < bParts.length ? bParts[i] : 0;
      if (av != bv) return av < bv ? -1 : 1;
    }
    return 0;
  }

  static List<int> _numericSegments(String version) {
    var value = version.trim();
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }
    final core = _numericCore.stringMatch(value);
    if (core == null) return const [];
    return [for (final segment in core.split('.')) int.tryParse(segment) ?? 0];
  }
}
