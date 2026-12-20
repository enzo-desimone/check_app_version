import 'package:check_app_version/src/domain/entities/update_decision.dart';
import 'package:check_app_version/src/presentation/ui/update_defaults.dart';
import 'package:flutter/material.dart';

/// A full-screen page informing the user about an update.
///
/// For mandatory updates (`decision.isForceUpdate`) it blocks back
/// navigation and is never closed, so the user can't continue without
/// updating. For soft updates it can be left normally.
class UpdatePage extends StatelessWidget {
  /// Creates an [UpdatePage].
  const UpdatePage({
    required this.decision,
    required this.onOpenStore,
    this.title = UpdateDefaults.requiredTitle,
    this.message,
    this.updateLabel = UpdateDefaults.updateNowLabel,
    this.icon = Icons.system_update,
    this.popAfterPressed = true,
    super.key,
  });

  /// The update decision result.
  final UpdateDecision decision;

  /// Invoked when the user taps the update button.
  final VoidCallback onOpenStore;

  /// Page title.
  final String title;

  /// Optional body message. Defaults to a text that matches the decision
  /// (unsupported version for minimum violations, new version otherwise).
  final String? message;

  /// Label for the update button.
  final String updateLabel;

  /// Icon displayed above the title.
  final IconData icon;

  /// Whether to leave the page after the update button is pressed.
  /// Ignored for mandatory updates.
  final bool popAfterPressed;

  void _onUpdatePressed(BuildContext context) {
    if (popAfterPressed && !decision.isForceUpdate) {
      Navigator.of(context).maybePop();
    }
    onOpenStore();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = message ?? UpdateDefaults.pageMessage(decision);

    return PopScope(
      canPop: !decision.isForceUpdate,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 80, color: theme.colorScheme.primary),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    body,
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => _onUpdatePressed(context),
                      child: Text(updateLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
