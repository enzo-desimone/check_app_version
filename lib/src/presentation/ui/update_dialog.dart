import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:check_app_version/src/presentation/ui/update_prompt_actions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Shows a themed [AlertDialog] (or [CupertinoAlertDialog] when
/// [adaptive] is `true` on iOS/macOS) informing the user about an
/// available update. Completes when the dialog closes.
///
/// - [decision] — the result of the version check.
/// - [onOpenStore] — callback to open the store page.
/// - [onLater] — called after "Later" is tapped, or when a soft update
///   dialog is dismissed by tapping outside or going back.
/// - [title] — dialog title override.
/// - [message] — dialog message override.
/// - [updateLabel] — text for the update button.
/// - [laterLabel] — text for the later button.
/// - [popAfterPressed] — closes the dialog when a button is tapped.
///   Mandatory updates are never closed.
/// - [adaptive] — renders a native `CupertinoAlertDialog` on iOS/macOS.
/// - [snoozeDuration] — snoozes soft updates on "Later" or dismissal.
/// - [showSkipVersion] — shows a "Skip this version" action for soft updates.
/// - [skipLabel] — text for the skip version button.
/// - [onSkipVersion] — optional callback when the user skips the version.
Future<void> showUpdateDialog(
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
  final body = message ?? UpdateDefaults.dialogMessage(decision);
  final canSkip = actions.canSkip(showSkipVersion: showSkipVersion);
  final useCupertino =
      adaptive &&
      (theme.platform == TargetPlatform.iOS ||
          theme.platform == TargetPlatform.macOS);

  if (useCupertino) {
    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: actions.isDismissible,
      builder: (ctx) => PopScope(
        canPop: actions.isDismissible,
        child: CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(body),
          ),
          actions: [
            if (canSkip)
              CupertinoDialogAction(
                onPressed: () => actions.skip(ctx),
                child: Text(skipLabel),
              ),
            if (actions.isDismissible)
              CupertinoDialogAction(
                onPressed: () => actions.later(ctx),
                child: Text(laterLabel),
              ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => actions.update(ctx),
              child: Text(updateLabel),
            ),
          ],
        ),
      ),
    );
  } else {
    await showDialog<void>(
      context: context,
      barrierDismissible: actions.isDismissible,
      builder: (ctx) => PopScope(
        canPop: actions.isDismissible,
        child: AlertDialog(
          title: Text(title, style: theme.textTheme.titleLarge),
          content: SingleChildScrollView(
            child: Text(body, style: theme.textTheme.bodyMedium),
          ),
          actions: [
            if (canSkip)
              TextButton(
                onPressed: () => actions.skip(ctx),
                child: Text(skipLabel),
              ),
            if (actions.isDismissible)
              TextButton(
                onPressed: () => actions.later(ctx),
                child: Text(laterLabel),
              ),
            FilledButton(
              onPressed: () => actions.update(ctx),
              child: Text(updateLabel),
            ),
          ],
        ),
      ),
    );
  }

  actions.onClosed();
}
