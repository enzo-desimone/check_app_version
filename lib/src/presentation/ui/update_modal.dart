import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:check_app_version/src/presentation/ui/update_prompt_actions.dart';
import 'package:flutter/material.dart';

/// Shows a modal bottom sheet for update prompts. Completes when the sheet
/// closes.
///
/// Non-dismissible when `decision.isForceUpdate` is true: the sheet then
/// stays open even after the update button is tapped. Dismissing a soft
/// update sheet (swipe, tap outside, back) counts as "Later".
/// The content scrolls when it doesn't fit (landscape, large fonts).
Future<void> showUpdateModal(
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
}) async {
  final actions = UpdatePromptActions(
    decision: decision,
    onOpenStore: onOpenStore,
    popAfterPressed: popAfterPressed,
    onLater: onLater,
    onSkipVersion: onSkipVersion,
    snoozeDuration: snoozeDuration,
  );
  final theme = Theme.of(context);
  final body = message ?? UpdateDefaults.modalMessage(decision);
  final canSkip = actions.canSkip(showSkipVersion: showSkipVersion);

  await showModalBottomSheet<void>(
    context: context,
    isDismissible: actions.isDismissible,
    enableDrag: actions.isDismissible,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => PopScope(
      canPop: actions.isDismissible,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.4,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Icon(
                Icons.system_update,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => actions.update(ctx),
                  child: Text(updateLabel),
                ),
              ),
              if (actions.isDismissible) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => actions.later(ctx),
                    child: Text(laterLabel),
                  ),
                ),
              ],
              if (canSkip) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => actions.skip(ctx),
                    child: Text(skipLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  actions.onClosed();
}
