import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/domain/services/version_comparator.dart';

/// Default (English) texts shared by every built-in update UI.
///
/// Every text can be overridden through the corresponding parameter of the
/// UI helpers, which is how apps localize them.
abstract final class UpdateDefaults {
  /// Title of the dialog.
  static const String dialogTitle = 'Update Available';

  /// Title of the modal sheet and the full-screen page.
  static const String requiredTitle = 'Update Required';

  /// Update button of the dialog and the overlay.
  static const String updateLabel = 'Update';

  /// Update button of the modal sheet and the full-screen page.
  static const String updateNowLabel = 'Update Now';

  /// "Remind me later" button.
  static const String laterLabel = 'Later';

  /// "Skip this version" button.
  static const String skipLabel = 'Skip this version';

  /// Body of the dialog.
  static String dialogMessage(UpdateDecision decision) => decision.isForceUpdate
      ? 'A required update${_suffix(_requiredVersion(decision))} '
            'is available. Please update to continue.'
      : 'A new version${_suffix(_newVersion(decision))} is available.';

  /// Body of the modal sheet.
  static String modalMessage(UpdateDecision decision) {
    if (!decision.isForceUpdate) {
      return 'A new version${_suffix(_newVersion(decision))} is available. '
          'Would you like to update?';
    }
    final required = _requiredVersion(decision);
    return required == null
        ? 'An update is required. Please update to continue using this app.'
        : 'Version $required or later is required. '
              'Please update to continue using this app.';
  }

  /// Body of the full-screen page.
  static String pageMessage(UpdateDecision decision) {
    if (decision.reason != UpdateReason.belowMinimum &&
        !decision.isForceUpdate) {
      return 'A new version${_suffix(_newVersion(decision))} is available.'
          '\n\nUpdate now to get the latest features and fixes.';
    }
    final installed = decision.installedVersion.trim();
    final required = _requiredVersion(decision);
    final current = installed.isEmpty
        ? 'Your current version'
        : 'Your current version ($installed)';
    final action = required == null
        ? 'Please update to the latest version'
        : 'Please update to version $required or later';
    return '$current is no longer supported.\n\n'
        '$action to continue using this app.';
  }

  /// Body of the overlay banner.
  static String overlayMessage(UpdateDecision decision) =>
      'A new version is available${_suffix(_newVersion(decision))}.';

  /// The minimum version to reach. Falls back to the latest one when the
  /// minimum is not meaningful (a build-only minimum leaves it at `0.0.0`).
  static String? _requiredVersion(UpdateDecision decision) =>
      _meaningful(decision.requiredMinVersion) ??
      _meaningful(decision.latestVersion);

  /// The newest known version, falling back to the minimum one.
  static String? _newVersion(UpdateDecision decision) =>
      _meaningful(decision.latestVersion) ??
      _meaningful(decision.requiredMinVersion);

  static String _suffix(String? version) =>
      version == null ? '' : ' (v$version)';

  static String? _meaningful(String? version) {
    final trimmed = version?.trim();
    return trimmed != null &&
            trimmed.isNotEmpty &&
            VersionComparator.compareVersions(trimmed, '0') > 0
        ? trimmed
        : null;
  }
}
