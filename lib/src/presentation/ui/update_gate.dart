import 'package:check_app_version/src/check_app_version_facade.dart';
import 'package:check_app_version/src/data/cache/snooze_manager.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/domain/entities/update_policy.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:check_app_version/src/presentation/ui/update_overlay.dart';
import 'package:flutter/material.dart';

/// Presentation style used by [UpdateGate] when an update is available.
enum UpdatePresentationStyle {
  /// Classic Material 3 [AlertDialog] (or adaptive Cupertino dialog).
  dialog,

  /// Swipeable Material 3 modal bottom sheet.
  modal,

  /// Full-screen blocking update page.
  page,

  /// Non-blocking animated top overlay banner inside a [Stack].
  overlay,
}

/// A declarative wrapper widget that automatically checks for app
/// updates on mount and (optionally) whenever the app resumes from
/// the background.
class UpdateGate extends StatefulWidget {
  /// Creates an [UpdateGate].
  const UpdateGate({
    required this.source,
    required this.onOpenStore,
    required this.child,
    this.policy = const UpdatePolicy(),
    this.style = UpdatePresentationStyle.dialog,
    this.checkOnResume = true,
    this.adaptive = false,
    this.snoozeDuration,
    this.showSkipVersion = false,
    this.title,
    this.message,
    this.updateLabel,
    this.laterLabel,
    this.skipLabel,
    this.onLater,
    this.onSkipVersion,
    this.onDecision,
    this.customChecker,
    super.key,
  });

  /// Version source: HTTP/HTTPS URL, asset path, raw JSON string,
  /// or `'store'` for zero-backend store lookup.
  final String source;

  /// Callback invoked when the user taps the update button.
  final VoidCallback onOpenStore;

  /// The main content widget wrapped by this gate.
  final Widget child;

  /// Policy controlling caching, platform override, and snooze behavior.
  final UpdatePolicy policy;

  /// Which UI layout to present when an update is available.
  final UpdatePresentationStyle style;

  /// Whether to re-run the version check when the app returns to the
  /// foreground (`AppLifecycleState.resumed`). Defaults to `true`.
  final bool checkOnResume;

  /// When `true` and [style] is [UpdatePresentationStyle.dialog],
  /// renders a native `CupertinoAlertDialog` on iOS and macOS.
  final bool adaptive;

  /// Optional snooze duration applied when the user taps "Later" or
  /// dismisses the overlay. Falls back to [UpdatePolicy.snoozeDuration].
  final Duration? snoozeDuration;

  /// Whether to display a "Skip this version" button on soft updates.
  final bool showSkipVersion;

  /// Optional custom title for the dialog, modal, or page.
  final String? title;

  /// Optional custom message body.
  final String? message;

  /// Optional custom label for the primary update button.
  final String? updateLabel;

  /// Optional custom label for the "Later" button.
  final String? laterLabel;

  /// Optional custom label for the "Skip this version" button.
  final String? skipLabel;

  /// Optional callback when the user taps "Later" or dismisses a soft
  /// update prompt.
  final VoidCallback? onLater;

  /// Optional callback when the user taps "Skip this version".
  final VoidCallback? onSkipVersion;

  /// Optional listener invoked every time a version check completes.
  final ValueChanged<UpdateDecision>? onDecision;

  /// Optional custom check function (useful for testing or custom
  /// pipelines). Its result goes through the same snooze / skip rules as
  /// [source] when [UpdatePolicy.respectSnooze] is `true`; if it throws,
  /// the check is reported as [UpdateReason.networkError].
  final Future<UpdateDecision> Function()? customChecker;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  UpdateDecision? _overlayDecision;

  /// `true` while a check runs or a prompt is open. Set before the first
  /// `await`, so a resume during a check can't start a second one and
  /// stack two prompts.
  bool _isBusy = false;

  Duration? get _effectiveSnooze =>
      widget.snoozeDuration ?? widget.policy.snoozeDuration;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _evaluateVersion());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.checkOnResume) {
      _evaluateVersion();
    }
  }

  Future<void> _evaluateVersion() async {
    if (!mounted || _isBusy) return;
    _isBusy = true;
    try {
      final decision = await _runCheck();
      if (!mounted) return;
      widget.onDecision?.call(decision);

      if (!decision.shouldUpdate) {
        if (_overlayDecision != null) setState(() => _overlayDecision = null);
        return;
      }
      await _present(decision);
    } finally {
      _isBusy = false;
    }
  }

  Future<UpdateDecision> _runCheck() async {
    final checker = widget.customChecker;
    if (checker == null) {
      return CheckAppVersion.get(widget.source, policy: widget.policy);
    }
    try {
      final decision = await checker();
      return widget.policy.respectSnooze
          ? SnoozeManager.instance.apply(decision)
          : decision;
    } catch (_) {
      return const UpdateDecision.error(UpdateReason.networkError);
    }
  }

  Future<void> _present(UpdateDecision decision) {
    switch (widget.style) {
      case UpdatePresentationStyle.overlay:
        setState(() => _overlayDecision = decision);
        return Future.value();
      case UpdatePresentationStyle.dialog:
        return CheckAppVersion.showUpdateDialog(
          context,
          decision: decision,
          onOpenStore: widget.onOpenStore,
          onLater: widget.onLater,
          title: widget.title ?? UpdateDefaults.dialogTitle,
          message: widget.message,
          updateLabel: widget.updateLabel ?? UpdateDefaults.updateLabel,
          laterLabel: widget.laterLabel ?? UpdateDefaults.laterLabel,
          adaptive: widget.adaptive,
          snoozeDuration: _effectiveSnooze,
          showSkipVersion: widget.showSkipVersion,
          skipLabel: widget.skipLabel ?? UpdateDefaults.skipLabel,
          onSkipVersion: widget.onSkipVersion,
        );
      case UpdatePresentationStyle.modal:
        return CheckAppVersion.showUpdateModal(
          context,
          decision: decision,
          onOpenStore: widget.onOpenStore,
          onLater: widget.onLater,
          title: widget.title ?? UpdateDefaults.requiredTitle,
          message: widget.message,
          updateLabel: widget.updateLabel ?? UpdateDefaults.updateNowLabel,
          laterLabel: widget.laterLabel ?? UpdateDefaults.laterLabel,
          snoozeDuration: _effectiveSnooze,
          showSkipVersion: widget.showSkipVersion,
          skipLabel: widget.skipLabel ?? UpdateDefaults.skipLabel,
          onSkipVersion: widget.onSkipVersion,
        );
      case UpdatePresentationStyle.page:
        return CheckAppVersion.showUpdatePage<void>(
          context,
          decision: decision,
          onOpenStore: widget.onOpenStore,
          title: widget.title ?? UpdateDefaults.requiredTitle,
          message: widget.message,
          updateLabel: widget.updateLabel ?? UpdateDefaults.updateNowLabel,
        );
    }
  }

  void _onOverlayDismissed() {
    if (mounted) setState(() => _overlayDecision = null);
    widget.onLater?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.style != UpdatePresentationStyle.overlay) return widget.child;

    // The child always stays the first child of the same Stack, so showing
    // or hiding the banner never rebuilds the app below it from scratch.
    final overlayDecision = _overlayDecision;
    return Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.topLeft,
      children: [
        widget.child,
        if (overlayDecision != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: UpdateOverlay(
              decision: overlayDecision,
              onOpenStore: widget.onOpenStore,
              message: widget.message,
              updateLabel: widget.updateLabel ?? UpdateDefaults.updateLabel,
              snoozeDuration: _effectiveSnooze,
              onDismiss: _onOverlayDismissed,
            ),
          ),
      ],
    );
  }
}
