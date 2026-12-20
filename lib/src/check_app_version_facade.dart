import 'dart:developer' as developer;
import 'dart:ui' show PlatformDispatcher;

import 'package:check_app_version/src/data/cache/in_memory_version_cache.dart';
import 'package:check_app_version/src/data/cache/snooze_manager.dart';
import 'package:check_app_version/src/data/datasources/endpoint_json_data_source.dart';
import 'package:check_app_version/src/data/datasources/file_json_data_source.dart';
import 'package:check_app_version/src/data/datasources/installed_app_info.dart';
import 'package:check_app_version/src/data/datasources/installed_app_info_io.dart'
    if (dart.library.js_interop) 'package:check_app_version/src/data/datasources/installed_app_info_web.dart';
import 'package:check_app_version/src/data/datasources/store_data_source.dart';
import 'package:check_app_version/src/data/repositories/version_repository_impl.dart';
import 'package:check_app_version/src/domain/entities/supported_platform.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/domain/entities/update_policy.dart';
import 'package:check_app_version/src/domain/usecases/check_for_update.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:check_app_version/src/presentation/ui/update_dialog.dart'
    as ui_dialog;
import 'package:check_app_version/src/presentation/ui/update_modal.dart'
    as ui_modal;
import 'package:check_app_version/src/presentation/ui/update_page.dart';
import 'package:flutter/foundation.dart'
    show Listenable, TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Log name used when [UpdatePolicy.debugMode] is on.
const _logName = 'check_app_version';

const _storeSourceType = 'store';
const _endpointSourceType = 'endpoint';
const _fileSourceType = 'file';

typedef _JsonLoader = Future<Map<String, dynamic>> Function();

/// Public facade for the check_app_version package.
///
/// Provides static entry points:
/// - [CheckAppVersion.get] automatically detects whether the source
///   is an HTTP endpoint, local asset, raw JSON string, or `'store'`.
/// - [CheckAppVersion.fromStores] queries Apple App Store or Google Play
///   directly without requiring a custom backend JSON file.
///
/// Both return a `Future<UpdateDecision>` and never throw: failures are
/// reported through [UpdateReason.networkError] / [UpdateReason.parseError].
class CheckAppVersion {
  CheckAppVersion._();

  /// Results shared across all calls.
  static final InMemoryVersionCache _cache = InMemoryVersionCache();

  /// Checks currently running, so that concurrent callers asking for the
  /// same source share one request instead of hitting the network twice.
  static final Map<VersionCacheKey, Future<UpdateDecision>> _inFlight = {};

  /// Checks for updates using a unified source.
  ///
  /// [source] can be an HTTP URL (starts with `http://` or `https://`), a
  /// local asset path, a raw JSON string, or `'store'` to query official
  /// app stores directly (see [fromStores]).
  /// [policy] controls caching, platform override, snooze, and debug
  /// logging. [httpClient] is used for HTTP sources (useful for testing);
  /// it is not closed.
  static Future<UpdateDecision> get(
    String source, {
    UpdatePolicy policy = const UpdatePolicy(),
    http.Client? httpClient,
  }) {
    final trimmed = source.trim();
    if (_isStoreSource(trimmed)) {
      return fromStores(policy: policy, httpClient: httpClient);
    }

    final isEndpoint = _isEndpoint(trimmed);
    final platform = policy.platform ?? _detectPlatform();
    return _check(
      context: 'get($trimmed)',
      policy: policy,
      platform: platform,
      cacheKey: InMemoryVersionCache.buildKey(
        sourceType: isEndpoint ? _endpointSourceType : _fileSourceType,
        path: trimmed,
        platform: platform.name,
      ),
      loader: isEndpoint
          ? EndpointJsonDataSource(
              url: trimmed,
              timeout: policy.httpTimeout,
              httpClient: httpClient,
            ).load
          : FileJsonDataSource(trimmed).load,
    );
  }

  /// Zero-backend version check that queries the official Apple App Store
  /// (iOS/macOS) or Google Play Store (Android) directly.
  ///
  /// - [bundleId] / [packageName]: overrides the auto-detected package name
  ///   from `PackageInfo.fromPlatform()`.
  /// - [appStoreId]: optional numeric Apple App Store ID for faster lookup.
  /// - [countryCode]: two-letter ISO store country code. Defaults to the
  ///   device locale's country, or `'us'` when the locale has none. The app
  ///   must be available in that store, otherwise the result is
  ///   [UpdateReason.platformUnsupported].
  /// - [forceUpdate]: when `true`, treats store updates as mandatory. Use it
  ///   with care: stores show a new version before every user can install
  ///   it (staged rollouts), which could block users on an update they
  ///   cannot download yet.
  /// - [policy]: controls caching, timeouts, snooze, and platform override.
  /// - [httpClient]: optional custom HTTP client (useful for testing); it
  ///   is not closed.
  ///
  /// Google Play has no public API, so its version is read from the store
  /// page HTML; if Google changes the page, the result becomes
  /// [UpdateReason.parseError] rather than a wrong decision.
  static Future<UpdateDecision> fromStores({
    String? bundleId,
    String? packageName,
    String? appStoreId,
    String? countryCode,
    bool forceUpdate = false,
    UpdatePolicy policy = const UpdatePolicy(),
    http.Client? httpClient,
  }) async {
    final platform = policy.platform ?? _detectPlatform();

    final InstalledAppInfo info;
    try {
      info = await getInstalledAppInfo();
    } catch (e, stackTrace) {
      return _failure(policy, 'fromStores()', e, stackTrace);
    }

    final resolvedBundleId = bundleId ?? packageName ?? info.packageName;
    final resolvedCountry = _resolveCountryCode(countryCode);
    final source = StoreDataSource(
      platform: platform,
      bundleId: resolvedBundleId,
      appStoreId: appStoreId,
      countryCode: resolvedCountry,
      forceUpdate: forceUpdate,
      timeout: policy.httpTimeout,
      httpClient: httpClient,
    );

    return _check(
      context: 'fromStores()',
      policy: policy,
      platform: platform,
      installedInfo: info,
      cacheKey: InMemoryVersionCache.buildKey(
        sourceType: _storeSourceType,
        path: [
          resolvedBundleId,
          appStoreId ?? '',
          resolvedCountry,
          '$forceUpdate',
        ].join('|'),
        platform: platform.name,
      ),
      loader: source.load,
    );
  }

  // ─── Cache management ──────────────────────────────

  /// Clears all cached results.
  static void clearCache() => _cache.clear();

  /// Removes the cached results of [source] for every platform.
  ///
  /// [source] is the value passed to [get]; `'store'` removes every
  /// [fromStores] result.
  static void invalidateCache(String source) {
    final trimmed = source.trim();
    if (_isStoreSource(trimmed)) {
      _cache.invalidateWhere(sourceType: _storeSourceType);
    } else {
      _cache.invalidateWhere(
        sourceType: _isEndpoint(trimmed)
            ? _endpointSourceType
            : _fileSourceType,
        path: trimmed,
      );
    }
  }

  // ─── Smart Snooze & Skip Version ───────────────────

  /// Snoozes non-mandatory update prompts for the given [duration].
  static void snooze(Duration duration) =>
      SnoozeManager.instance.snooze(duration);

  /// Marks a specific [version] (e.g. `"1.6.0"`) as skipped so soft
  /// update prompts won't trigger for that version again.
  static void skipVersion(String version) =>
      SnoozeManager.instance.skipVersion(version);

  /// Whether soft updates are currently snoozed.
  static bool get isSnoozed => SnoozeManager.instance.isSnoozed;

  /// When the active snooze ends, or `null` when none is active.
  static DateTime? get snoozedUntil => SnoozeManager.instance.snoozedUntil;

  /// Versions explicitly skipped by the user.
  static Set<String> get skippedVersions =>
      SnoozeManager.instance.skippedVersions;

  /// Whether [version] has been explicitly skipped by the user.
  static bool isVersionSkipped(String version) =>
      SnoozeManager.instance.isVersionSkipped(version);

  /// Clears active snooze timers and all skipped versions.
  static void clearSnooze() => SnoozeManager.instance.clear();

  /// Restores snooze state saved by the app (e.g. on startup).
  ///
  /// Snooze and skip state is kept in memory only; to make it survive app
  /// restarts, persist [snoozedUntil] and [skippedVersions] whenever
  /// [snoozeChanges] notifies, and restore them here.
  static void restoreSnooze({
    DateTime? snoozedUntil,
    Iterable<String> skippedVersions = const [],
  }) => SnoozeManager.instance.restore(
    snoozedUntil: snoozedUntil,
    skippedVersions: skippedVersions,
  );

  /// Notifies whenever the snooze or skipped versions change, including
  /// when the user taps "Later" or "Skip this version" in a built-in UI.
  static Listenable get snoozeChanges => SnoozeManager.instance;

  // ─── Check pipeline ────────────────────────────────

  static Future<UpdateDecision> _check({
    required String context,
    required UpdatePolicy policy,
    required SupportedPlatform platform,
    required VersionCacheKey cacheKey,
    required _JsonLoader loader,
    InstalledAppInfo? installedInfo,
  }) async {
    if (!policy.forceRefresh) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        _debug(policy, 'Cache hit for key: $cacheKey');
        return _applySnooze(policy, cached.copyWith(isCached: true));
      }
    }

    final decision = await (_inFlight[cacheKey] ??= _fetch(
      context: context,
      policy: policy,
      platform: platform,
      cacheKey: cacheKey,
      loader: loader,
      installedInfo: installedInfo,
    ).whenComplete(() => _forgetInFlight(cacheKey)));

    return _applySnooze(policy, decision);
  }

  static Future<UpdateDecision> _fetch({
    required String context,
    required UpdatePolicy policy,
    required SupportedPlatform platform,
    required VersionCacheKey cacheKey,
    required _JsonLoader loader,
    InstalledAppInfo? installedInfo,
  }) async {
    try {
      final info = installedInfo ?? await getInstalledAppInfo();
      _debug(
        policy,
        'Installed: ${info.version}+${info.buildNumber} on ${platform.name}',
      );

      final decision =
          await CheckForUpdate(VersionRepositoryImpl(loader: loader)).call(
            platform: platform,
            installedVersion: info.version,
            installedBuild: int.tryParse(info.buildNumber.trim()),
          );
      _debug(policy, 'Decision: ${decision.reason.name}');

      _cache.put(cacheKey, decision, ttl: policy.cacheTtl);
      return decision;
    } catch (e, stackTrace) {
      return _failure(policy, context, e, stackTrace);
    }
  }

  /// Must not return the removed future: `whenComplete` would then wait
  /// for the very future it belongs to and never complete.
  static void _forgetInFlight(VersionCacheKey cacheKey) {
    _inFlight.remove(cacheKey);
  }

  static UpdateDecision _applySnooze(
    UpdatePolicy policy,
    UpdateDecision decision,
  ) => policy.respectSnooze ? SnoozeManager.instance.apply(decision) : decision;

  static UpdateDecision _failure(
    UpdatePolicy policy,
    String context,
    Object error,
    StackTrace stackTrace,
  ) {
    if (policy.debugMode) {
      developer.log(
        '[$context] $error',
        name: _logName,
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
    }
    return UpdateDecision.error(
      error is FormatException || error is TypeError
          ? UpdateReason.parseError
          : UpdateReason.networkError,
    );
  }

  // ─── Helpers ───────────────────────────────────────

  static bool _isStoreSource(String source) =>
      source == 'store' || source.startsWith('store://');

  static bool _isEndpoint(String source) =>
      source.startsWith('http://') || source.startsWith('https://');

  static String _resolveCountryCode(String? countryCode) {
    final explicit = countryCode?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit.toLowerCase();
    final deviceCountry = PlatformDispatcher.instance.locale.countryCode;
    return deviceCountry != null &&
            RegExp(r'^[A-Za-z]{2}$').hasMatch(deviceCountry)
        ? deviceCountry.toLowerCase()
        : 'us';
  }

  /// Detects the current platform using Flutter's [defaultTargetPlatform]
  /// and [kIsWeb]. Works on all platforms including web (no `dart:io`).
  static SupportedPlatform _detectPlatform() {
    if (kIsWeb) return SupportedPlatform.web;

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => SupportedPlatform.android,
      TargetPlatform.iOS => SupportedPlatform.ios,
      TargetPlatform.macOS => SupportedPlatform.macos,
      TargetPlatform.windows => SupportedPlatform.windows,
      TargetPlatform.linux => SupportedPlatform.linux,
      TargetPlatform.fuchsia => SupportedPlatform.android,
    };
  }

  /// Logs an informational message when debug mode is on.
  static void _debug(UpdatePolicy policy, String msg) {
    if (policy.debugMode) developer.log(msg, name: _logName);
  }

  // ─── UI Presentation Helpers ─────────────────────────

  /// Shows a themed [AlertDialog] (or native `CupertinoAlertDialog`
  /// when [adaptive] is `true` on iOS/macOS) informing the user about
  /// an available update.
  ///
  /// See `showUpdateDialog` in `update_dialog.dart` for the behavior of
  /// each parameter. Mandatory updates can't be dismissed: the dialog
  /// stays open even after the update button is tapped.
  static Future<void> showUpdateDialog(
    BuildContext context, {
    required UpdateDecision decision,
    required VoidCallback onOpenStore,
    VoidCallback? onLater,
    String title = UpdateDefaults.dialogTitle,
    String? message,
    String updateLabel = UpdateDefaults.updateLabel,
    String laterLabel = UpdateDefaults.laterLabel,
    bool popAfterPressed = true,
    bool adaptive = false,
    Duration? snoozeDuration,
    bool showSkipVersion = false,
    String skipLabel = UpdateDefaults.skipLabel,
    VoidCallback? onSkipVersion,
  }) {
    return ui_dialog.showUpdateDialog(
      context,
      decision: decision,
      onOpenStore: onOpenStore,
      onLater: onLater,
      title: title,
      message: message,
      updateLabel: updateLabel,
      laterLabel: laterLabel,
      popAfterPressed: popAfterPressed,
      adaptive: adaptive,
      snoozeDuration: snoozeDuration,
      showSkipVersion: showSkipVersion,
      skipLabel: skipLabel,
      onSkipVersion: onSkipVersion,
    );
  }

  /// Shows a modal bottom sheet for update prompts.
  ///
  /// Mandatory updates can't be dismissed: the sheet stays open even
  /// after the update button is tapped.
  static Future<void> showUpdateModal(
    BuildContext context, {
    required UpdateDecision decision,
    required VoidCallback onOpenStore,
    VoidCallback? onLater,
    String title = UpdateDefaults.requiredTitle,
    String? message,
    String updateLabel = UpdateDefaults.updateNowLabel,
    String laterLabel = UpdateDefaults.laterLabel,
    bool popAfterPressed = true,
    Duration? snoozeDuration,
    bool showSkipVersion = false,
    String skipLabel = UpdateDefaults.skipLabel,
    VoidCallback? onSkipVersion,
  }) {
    return ui_modal.showUpdateModal(
      context,
      decision: decision,
      onOpenStore: onOpenStore,
      onLater: onLater,
      title: title,
      message: message,
      updateLabel: updateLabel,
      laterLabel: laterLabel,
      popAfterPressed: popAfterPressed,
      snoozeDuration: snoozeDuration,
      showSkipVersion: showSkipVersion,
      skipLabel: skipLabel,
      onSkipVersion: onSkipVersion,
    );
  }

  /// Navigates to a full-screen [UpdatePage] informing the user about an
  /// update. For mandatory updates the page can't be left.
  static Future<T?> showUpdatePage<T extends Object?>(
    BuildContext context, {
    required UpdateDecision decision,
    required VoidCallback onOpenStore,
    String title = UpdateDefaults.requiredTitle,
    String? message,
    String updateLabel = UpdateDefaults.updateNowLabel,
    IconData icon = Icons.system_update,
    bool popAfterPressed = true,
  }) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        builder: (_) => UpdatePage(
          decision: decision,
          onOpenStore: onOpenStore,
          title: title,
          message: message,
          updateLabel: updateLabel,
          icon: icon,
          popAfterPressed: popAfterPressed,
        ),
      ),
    );
  }
}
