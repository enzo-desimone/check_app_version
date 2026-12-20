import 'package:check_app_version/src/data/cache/snooze_manager.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:flutter/widgets.dart';

/// Button behavior shared by the update dialog and the update modal.
///
/// - **Update** closes the prompt (when [popAfterPressed]) and opens the
///   store. A mandatory prompt is never closed, so the user can't get past
///   it by tapping the button and coming back.
/// - **Later** snoozes for [snoozeDuration], closes the prompt and calls
///   [onLater].
/// - **Skip** remembers the latest version as skipped, closes the prompt
///   and calls [onSkipVersion].
/// - Closing a soft prompt without a button (barrier tap, back gesture,
///   swipe down) counts as **Later**.
///
/// With `popAfterPressed: false` the prompt is left open, except for Later
/// and Skip without a callback, which would otherwise have no way to close.
class UpdatePromptActions {
  /// Creates the actions for one prompt.
  UpdatePromptActions({
    required this.decision,
    required this.onOpenStore,
    required this.popAfterPressed,
    this.onLater,
    this.onSkipVersion,
    this.snoozeDuration,
  });

  /// The decision the prompt is about.
  final UpdateDecision decision;

  /// Opens the store page.
  final VoidCallback onOpenStore;

  /// Whether buttons close the prompt.
  final bool popAfterPressed;

  /// Called on Later, and when a soft prompt is dismissed.
  final VoidCallback? onLater;

  /// Called on Skip.
  final VoidCallback? onSkipVersion;

  /// Snooze applied on Later.
  final Duration? snoozeDuration;

  bool _buttonPressed = false;

  /// Whether the prompt may be dismissed (soft updates only).
  bool get isDismissible => !decision.isForceUpdate;

  /// Whether a Skip button makes sense for this decision.
  bool canSkip({required bool showSkipVersion}) =>
      showSkipVersion &&
      !decision.isForceUpdate &&
      (decision.latestVersion?.trim().isNotEmpty ?? false);

  /// Handles the Update button.
  void update(BuildContext context) {
    _buttonPressed = true;
    if (popAfterPressed && isDismissible) Navigator.of(context).pop();
    onOpenStore();
  }

  /// Handles the Later button.
  void later(BuildContext context) {
    _buttonPressed = true;
    _snooze();
    if (popAfterPressed || onLater == null) Navigator.of(context).pop();
    onLater?.call();
  }

  /// Handles the Skip button.
  void skip(BuildContext context) {
    _buttonPressed = true;
    final latest = decision.latestVersion?.trim();
    if (latest != null && latest.isNotEmpty) {
      SnoozeManager.instance.skipVersion(latest);
    }
    if (popAfterPressed || onSkipVersion == null) Navigator.of(context).pop();
    onSkipVersion?.call();
  }

  /// Must be called once the prompt route has closed.
  void onClosed() {
    if (_buttonPressed || !isDismissible) return;
    _snooze();
    onLater?.call();
  }

  void _snooze() {
    final duration = snoozeDuration;
    if (duration != null) SnoozeManager.instance.snooze(duration);
  }
}
