import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:flutter/foundation.dart';

/// Manages "Remind me later" (snooze) and "Skip this version" state
/// for non-mandatory updates.
///
/// Mandatory updates (`decision.isForceUpdate == true`) are never
/// suppressed by snooze or skip rules.
///
/// The state lives in memory only. Listen to this notifier to persist it
/// (e.g. with `shared_preferences`) and call [restore] on startup.
class SnoozeManager extends ChangeNotifier {
  /// Global shared instance used by `CheckAppVersion` and UI helpers.
  static final SnoozeManager instance = SnoozeManager();

  DateTime? _snoozedUntil;
  final Set<String> _skippedVersions = <String>{};

  /// The timestamp until which soft updates are snoozed, or `null` when no
  /// snooze is active.
  DateTime? get snoozedUntil {
    final until = _snoozedUntil;
    return until != null && DateTime.now().isBefore(until) ? until : null;
  }

  /// Unmodifiable view of versions explicitly skipped by the user.
  Set<String> get skippedVersions => Set.unmodifiable(_skippedVersions);

  /// Whether soft updates are currently snoozed.
  bool get isSnoozed => snoozedUntil != null;

  /// Snoozes soft update notifications for the given [duration].
  void snooze(Duration duration) {
    _snoozedUntil = DateTime.now().add(duration);
    notifyListeners();
  }

  /// Marks a specific [version] (e.g. `"1.6.0"`) as skipped so soft
  /// update prompts won't trigger for that version again.
  void skipVersion(String version) {
    final trimmed = version.trim();
    if (trimmed.isNotEmpty && _skippedVersions.add(trimmed)) {
      notifyListeners();
    }
  }

  /// Returns `true` if [version] has been explicitly skipped.
  bool isVersionSkipped(String version) =>
      _skippedVersions.contains(version.trim());

  /// Replaces the current state, e.g. with values persisted by the app.
  void restore({
    DateTime? snoozedUntil,
    Iterable<String> skippedVersions = const [],
  }) {
    _snoozedUntil = snoozedUntil;
    _skippedVersions
      ..clear()
      ..addAll(skippedVersions.map((v) => v.trim()).where((v) => v.isNotEmpty));
    notifyListeners();
  }

  /// Clears both active snooze timers and all skipped versions.
  void clear() {
    _snoozedUntil = null;
    _skippedVersions.clear();
    notifyListeners();
  }

  /// Evaluates [decision] against current snooze and skipped-version
  /// state.
  ///
  /// If [decision] is a soft update (`shouldUpdate && !isForceUpdate`),
  /// returns a modified [UpdateDecision] with `shouldUpdate: false`
  /// and [UpdateReason.snoozed] or [UpdateReason.skippedVersion] when
  /// applicable.
  UpdateDecision apply(UpdateDecision decision) {
    if (!decision.shouldUpdate || decision.isForceUpdate) {
      return decision;
    }

    final targetVersion = decision.latestVersion?.trim();
    if (targetVersion != null &&
        targetVersion.isNotEmpty &&
        isVersionSkipped(targetVersion)) {
      return decision.copyWith(
        shouldUpdate: false,
        reason: UpdateReason.skippedVersion,
      );
    }

    if (isSnoozed) {
      return decision.copyWith(
        shouldUpdate: false,
        reason: UpdateReason.snoozed,
      );
    }

    return decision;
  }
}
