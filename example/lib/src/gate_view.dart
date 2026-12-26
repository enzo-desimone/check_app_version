import 'package:check_app_version/check_app_version.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'code_panel.dart';
import 'gate_scene.dart';
import 'gate_status.dart';
import 'gate_theme.dart';
import 'punch.dart';
import 'rules.dart';
import 'version_wheels.dart';

/// The whole screen: the rules, the gate, and what the package answers.
class GateView extends StatelessWidget {
  const GateView({
    required this.rules,
    required this.onRulesChanged,
    required this.style,
    required this.onStyleChanged,
    required this.status,
    required this.installedVersion,
    required this.punches,
    required this.onGoThrough,
    super.key,
  });

  final Rules rules;
  final ValueChanged<Rules> onRulesChanged;
  final UpdatePresentationStyle style;
  final ValueChanged<UpdatePresentationStyle> onStyleChanged;
  final GateStatus status;
  final String installedVersion;
  final List<Punch> punches;
  final VoidCallback onGoThrough;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final window = constraints.biggest;
        final isWide = window.width >= 900;
        final gutter = (window.width * 0.045).clamp(16.0, 48.0);
        final gate = [
          GateScene(
            status: status,
            version: installedVersion,
            height: isWide
                ? (window.height * 0.46).clamp(200, 520)
                : (window.height * 0.25).clamp(150, 300),
          ),
          PunchedStrip(punches: punches, height: isWide ? 60 : 44),
        ];
        final code = CodePanel(rules: rules, style: style, gutter: gutter);

        if (!isWide) {
          return SafeArea(
            // Unlike a ListView, it keeps the gate when it is out of sight.
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 14, gutter, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 14,
                      children: [
                        _Title(installedVersion: installedVersion),
                        _RulesForm(rules: rules, onChanged: onRulesChanged),
                      ],
                    ),
                  ),
                  ...gate,
                  Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 14, gutter, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 14,
                      children: [
                        _Verdict(status: status),
                        _GoButton(status: status, onPressed: onGoThrough),
                        _StylePicker(style: style, onChanged: onStyleChanged),
                      ],
                    ),
                  ),
                  code,
                ],
              ),
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SafeArea(
                right: false,
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 24),
                          child: _Title(
                            installedVersion: installedVersion,
                            isLarge: true,
                          ),
                        ),
                        ...gate,
                        Padding(
                          padding: EdgeInsets.fromLTRB(gutter, 22, gutter, 28),
                          // The button goes below if there is no room.
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 24,
                            runSpacing: 14,
                            children: [
                              SizedBox(
                                width: 380,
                                child: _Verdict(status: status),
                              ),
                              _GoButton(status: status, onPressed: onGoThrough),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            VerticalDivider(
              width: 2,
              thickness: 2,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            SizedBox(
              width: (window.width * 0.36).clamp(392, 560),
              child: SafeArea(
                left: false,
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 24,
                        children: [
                          _RulesForm(rules: rules, onChanged: onRulesChanged),
                          _StylePicker(style: style, onChanged: onStyleChanged),
                        ],
                      ),
                    ),
                    CodePanel(rules: rules, style: style, gutter: 28),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title({required this.installedVersion, this.isLarge = false});

  final String installedVersion;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: isLarge ? 8 : 3,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Who gets through?',
            style: text.headlineMedium?.copyWith(
              fontSize: isLarge ? 52 : 28,
              height: 1.1,
              letterSpacing: isLarge ? -1.8 : -0.8,
            ),
          ),
        ),
        Text(
          installedVersion.isEmpty
              ? 'Decide what your server asks for, then try the gate.'
              : 'This app is version $installedVersion. Decide what your '
                    'server asks for, then try the gate.',
          style: isLarge ? text.bodyLarge : text.bodyMedium,
        ),
      ],
    );
  }
}

class _RulesForm extends StatelessWidget {
  const _RulesForm({required this.rules, required this.onChanged});

  final Rules rules;
  final ValueChanged<Rules> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 14,
        children: [
          VersionWheels(
            label: 'Oldest allowed',
            version: rules.minimum,
            onChanged: (version) => onChanged(rules.withMinimum(version)),
          ),
          VersionWheels(
            label: 'Latest',
            version: rules.latest,
            onChanged: (version) => onChanged(rules.withLatest(version)),
          ),
        ],
      ),
      MergeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onChanged(rules.withBlocksOlder(!rules.blocksOlder)),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  'Stop the versions that are too old',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Switch(
                value: rules.blocksOlder,
                onChanged: (value) => onChanged(rules.withBlocksOlder(value)),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _GoButton extends StatelessWidget {
  const _GoButton({required this.status, required this.onPressed});

  final GateStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isChecking = status is Checking;
    return FilledButton(
      onPressed: isChecking ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(220, 60),
        textStyle: Theme.of(context).textTheme.titleLarge,
      ),
      child: Text(isChecking ? 'Checking the ticket' : 'Go through the gate'),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.status});

  final GateStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, explanation) = _words;
    return Container(
      // The button below must not move while the words change.
      constraints: BoxConstraints(
        minHeight: MediaQuery.textScalerOf(context).scale(78),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            Text(explanation, style: theme.textTheme.bodyMedium),
            if (status case Checked(:final decision))
              Text(
                '${decision.reason.name}, '
                'isForceUpdate: ${decision.isForceUpdate}',
                style: const TextStyle(
                  fontFamily: monospace,
                  fontFeatures: noLigatures,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            // Also changes when the user presses "Later" in a notice.
            ListenableBuilder(
              listenable: CheckAppVersion.snoozeChanges,
              builder: (context, _) =>
                  CheckAppVersion.isSnoozed ||
                      CheckAppVersion.skippedVersions.isNotEmpty
                  ? TextButton(
                      onPressed: CheckAppVersion.clearSnooze,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      child: const Text('Forget “Later” and “Skip”'),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  (String, String) get _words => switch (status) {
    Waiting() => (
      'The gate is shut',
      'It opens if the installed version follows your rules.',
    ),
    Checking() => ('One moment', 'The package is comparing the versions.'),
    StoreOpened() => (
      'Your app opens the store here',
      'Which page to open is up to you: the package tells you when.',
    ),
    Checked(isFailed: true) => (
      'The ticket cannot be read',
      kIsWeb
          ? 'On the web, the installed version is in version.json, next to '
                'index.html. Check that your server sends it.'
          : 'The check failed. The package never stops the user for this.',
    ),
    Checked(:final decision) => switch (decision.reason) {
      UpdateReason.upToDate => (
        'Go through',
        'This is the latest version: there is nothing to say.',
      ),
      UpdateReason.belowMinimum when decision.isForceUpdate => (
        'Stop. Update first',
        'Version ${decision.requiredMinVersion} or later is required.',
      ),
      UpdateReason.belowMinimum => (
        'Go through, but update',
        'It is too old, but your rules let it through.',
      ),
      UpdateReason.snoozed => (
        'Go through, without a notice',
        'You chose “Later”: the next notice is in 3 days.',
      ),
      UpdateReason.skippedVersion => (
        'Go through, without a notice',
        'You skipped ${decision.latestVersion}: the next notice is for a '
            'newer version.',
      ),
      _ => (
        'Go through, update soon',
        'Version ${decision.latestVersion} is out, and a notice says so.',
      ),
    },
  };
}

class _StylePicker extends StatelessWidget {
  const _StylePicker({required this.style, required this.onChanged});

  final UpdatePresentationStyle style;
  final ValueChanged<UpdatePresentationStyle> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(
        'Show the notice as',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      SegmentedButton<UpdatePresentationStyle>(
        showSelectedIcon: false,
        selected: {style},
        onSelectionChanged: (selection) => onChanged(selection.single),
        segments: [
          for (final (value, label) in const [
            (UpdatePresentationStyle.dialog, 'Dialog'),
            (UpdatePresentationStyle.modal, 'Sheet'),
            (UpdatePresentationStyle.page, 'Page'),
            (UpdatePresentationStyle.overlay, 'Banner'),
          ])
            ButtonSegment(
              value: value,
              label: FittedBox(child: Text(label, maxLines: 1)),
            ),
        ],
      ),
    ],
  );
}
