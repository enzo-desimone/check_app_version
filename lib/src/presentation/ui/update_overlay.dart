import 'package:check_app_version/src/data/cache/snooze_manager.dart';
import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:flutter/material.dart';

/// A non-blocking overlay banner widget that notifies the
/// user about an available update.
///
/// Place this at the top of your widget tree (e.g. inside
/// a [Stack]) to show a dismissible banner. Mandatory updates have no
/// close button.
class UpdateOverlay extends StatefulWidget {
  /// Creates an [UpdateOverlay].
  const UpdateOverlay({
    required this.decision,
    required this.onOpenStore,
    this.onDismiss,
    this.message,
    this.updateLabel = UpdateDefaults.updateLabel,
    this.snoozeDuration,
    super.key,
  });

  /// The update decision result.
  final UpdateDecision decision;

  /// Invoked when the user taps the update action.
  final VoidCallback onOpenStore;

  /// Invoked when the user dismisses the banner.
  final VoidCallback? onDismiss;

  /// Optional custom message.
  final String? message;

  /// Label for the update action.
  final String updateLabel;

  /// Optional duration to snooze soft updates when dismissed.
  final Duration? snoozeDuration;

  @override
  State<UpdateOverlay> createState() => _UpdateOverlayState();
}

class _UpdateOverlayState extends State<UpdateOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_isDismissing) return;
    _isDismissing = true;

    final snoozeDuration = widget.snoozeDuration;
    if (snoozeDuration != null) SnoozeManager.instance.snooze(snoozeDuration);

    await _controller.reverse();
    if (mounted) widget.onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text =
        widget.message ?? UpdateDefaults.overlayMessage(widget.decision);

    return SlideTransition(
      position: _slideAnimation,
      child: Material(
        elevation: 4,
        color: theme.colorScheme.primaryContainer,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenStore,
                  child: Text(widget.updateLabel),
                ),
                if (!widget.decision.isForceUpdate)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _dismiss,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
