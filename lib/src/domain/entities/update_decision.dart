import 'package:check_app_version/src/domain/entities/json_readers.dart';

/// The reason for the update decision.
enum UpdateReason {
  /// The installed version meets or exceeds all thresholds.
  upToDate,

  /// The installed version is below the minimum required.
  belowMinimum,

  /// The installed version is below the latest but above
  /// the minimum — eligible for soft update prompt.
  belowLatest,

  /// A network error occurred while fetching version info.
  networkError,

  /// The JSON could not be parsed.
  parseError,

  /// The current platform is not present in the config.
  platformUnsupported,

  /// The result was served from cache.
  @Deprecated(
    'No longer emitted: cached results keep their original reason. '
    'Check UpdateDecision.isCached instead.',
  )
  cached,

  /// Soft update prompt was suppressed because the user snoozed it.
  snoozed,

  /// Soft update prompt was suppressed because the user skipped this version.
  skippedVersion,
}

/// The result of a version check operation.
class UpdateDecision {
  /// Creates an [UpdateDecision].
  const UpdateDecision({
    required this.shouldUpdate,
    required this.isForceUpdate,
    required this.reason,
    this.installedVersion = '',
    this.installedBuild = 0,
    this.requiredMinVersion = '',
    this.requiredMinBuild = 0,
    this.latestVersion,
    this.latestBuild,
    this.appStoreId,
    this.productId,
    this.isCached = false,
  });

  /// Creates an [UpdateDecision] from a JSON map.
  factory UpdateDecision.fromJson(Map<String, dynamic> json) {
    final reasonName = readString(json['reason']);
    return UpdateDecision(
      shouldUpdate: readBool(json['should_update']) ?? false,
      isForceUpdate: readBool(json['is_force_update']) ?? false,
      reason: UpdateReason.values.firstWhere(
        (e) => e.name == reasonName,
        orElse: () => UpdateReason.parseError,
      ),
      installedVersion: readString(json['installed_version']) ?? '',
      installedBuild: readInt(json['installed_build']) ?? 0,
      requiredMinVersion: readString(json['required_min_version']) ?? '',
      requiredMinBuild: readInt(json['required_min_build']) ?? 0,
      latestVersion: readString(json['latest_version']),
      latestBuild: readInt(json['latest_build']),
      appStoreId: readString(json['app_store_id']),
      productId: readString(json['product_id']),
      isCached: readBool(json['is_cached']) ?? false,
    );
  }

  /// Convenience constructor for error / edge-case results.
  const UpdateDecision.error(UpdateReason errorReason)
    : this(shouldUpdate: false, isForceUpdate: false, reason: errorReason);

  /// Whether an update is available.
  final bool shouldUpdate;

  /// Whether the update is mandatory (force update).
  final bool isForceUpdate;

  /// The reason classification.
  final UpdateReason reason;

  /// Currently installed version string.
  final String installedVersion;

  /// Currently installed build number (`0` when it is unknown or not
  /// numeric).
  final int installedBuild;

  /// Minimum required version from config.
  final String requiredMinVersion;

  /// Minimum required build from config.
  final int requiredMinBuild;

  /// Latest available version (optional).
  final String? latestVersion;

  /// Latest available build (optional).
  final int? latestBuild;

  /// iOS / macOS App Store ID (metadata only).
  final String? appStoreId;

  /// Windows Store product ID (metadata only).
  final String? productId;

  /// Whether this result was served from the in-memory cache instead of a
  /// fresh fetch. [reason] always keeps the original classification.
  final bool isCached;

  /// Serializes to a JSON-compatible map.
  Map<String, dynamic> toJson() => {
    'should_update': shouldUpdate,
    'is_force_update': isForceUpdate,
    'reason': reason.name,
    'installed_version': installedVersion,
    'installed_build': installedBuild,
    'required_min_version': requiredMinVersion,
    'required_min_build': requiredMinBuild,
    'latest_version': ?latestVersion,
    'latest_build': ?latestBuild,
    'app_store_id': ?appStoreId,
    'product_id': ?productId,
    'is_cached': isCached,
  };

  /// Returns a copy with the given fields replaced.
  UpdateDecision copyWith({
    bool? shouldUpdate,
    bool? isForceUpdate,
    UpdateReason? reason,
    String? installedVersion,
    int? installedBuild,
    String? requiredMinVersion,
    int? requiredMinBuild,
    String? latestVersion,
    int? latestBuild,
    String? appStoreId,
    String? productId,
    bool? isCached,
  }) {
    return UpdateDecision(
      shouldUpdate: shouldUpdate ?? this.shouldUpdate,
      isForceUpdate: isForceUpdate ?? this.isForceUpdate,
      reason: reason ?? this.reason,
      installedVersion: installedVersion ?? this.installedVersion,
      installedBuild: installedBuild ?? this.installedBuild,
      requiredMinVersion: requiredMinVersion ?? this.requiredMinVersion,
      requiredMinBuild: requiredMinBuild ?? this.requiredMinBuild,
      latestVersion: latestVersion ?? this.latestVersion,
      latestBuild: latestBuild ?? this.latestBuild,
      appStoreId: appStoreId ?? this.appStoreId,
      productId: productId ?? this.productId,
      isCached: isCached ?? this.isCached,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateDecision &&
          runtimeType == other.runtimeType &&
          shouldUpdate == other.shouldUpdate &&
          isForceUpdate == other.isForceUpdate &&
          reason == other.reason &&
          installedVersion == other.installedVersion &&
          installedBuild == other.installedBuild &&
          requiredMinVersion == other.requiredMinVersion &&
          requiredMinBuild == other.requiredMinBuild &&
          latestVersion == other.latestVersion &&
          latestBuild == other.latestBuild &&
          appStoreId == other.appStoreId &&
          productId == other.productId &&
          isCached == other.isCached;

  @override
  int get hashCode => Object.hash(
    shouldUpdate,
    isForceUpdate,
    reason,
    installedVersion,
    installedBuild,
    requiredMinVersion,
    requiredMinBuild,
    latestVersion,
    latestBuild,
    appStoreId,
    productId,
    isCached,
  );

  @override
  String toString() =>
      'UpdateDecision('
      'shouldUpdate: $shouldUpdate, '
      'isForceUpdate: $isForceUpdate, '
      'reason: $reason, '
      'installedVersion: $installedVersion, '
      'installedBuild: $installedBuild, '
      'requiredMinVersion: $requiredMinVersion, '
      'requiredMinBuild: $requiredMinBuild, '
      'latestVersion: $latestVersion, '
      'latestBuild: $latestBuild, '
      'appStoreId: $appStoreId, '
      'productId: $productId, '
      'isCached: $isCached)';
}
