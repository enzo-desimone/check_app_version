import 'dart:async';

import 'package:check_app_version/check_app_version.dart';
import 'package:flutter/material.dart';

import 'src/gate_status.dart';
import 'src/gate_theme.dart';
import 'src/gate_view.dart';
import 'src/punch.dart';
import 'src/rules.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Check App Version',
    debugShowCheckedModeBanner: false,
    theme: gateTheme(Brightness.light),
    darkTheme: gateTheme(Brightness.dark),
    home: const GatePage(),
  );
}

/// Checks the version by hand, to show every step.
///
/// Most apps only need an [UpdateGate] around their home page: it does the
/// same by itself, on startup and when the user comes back to the app.
class GatePage extends StatefulWidget {
  const GatePage({super.key});

  @override
  State<GatePage> createState() => _GatePageState();
}

class _GatePageState extends State<GatePage> {
  Rules _rules = const Rules();
  UpdatePresentationStyle _style = UpdatePresentationStyle.dialog;
  GateStatus _status = const Waiting();
  String _installedVersion = '';
  final List<Punch> _punches = [];

  /// The decision that the banner is showing.
  UpdateDecision? _banner;

  @override
  void initState() {
    super.initState();
    unawaited(_readInstalledVersion());
  }

  /// Every decision also tells which version is installed.
  Future<void> _readInstalledVersion() async {
    final decision = await CheckAppVersion.get(_rules.toJson());
    if (mounted) setState(() => _installedVersion = decision.installedVersion);
  }

  Future<void> _goThrough() async {
    setState(() {
      _status = const Checking();
      _banner = null;
    });
    final (decision, _) = await (
      // A real app passes the address of its version.json, or 'store'.
      CheckAppVersion.get(_rules.toJson()),
      // The check takes no time without a network: wait for the ticket.
      Future<void>.delayed(const Duration(milliseconds: 520)),
    ).wait;
    if (!mounted) return;

    final checked = Checked(decision);
    setState(() {
      _status = checked;
      _punches.add(checked.punch);
    });
    if (!decision.shouldUpdate) return;

    // Leave the time to look at the gate.
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (mounted && _status == checked) await _showNotice(decision);
  }

  Future<void> _showNotice(UpdateDecision decision) async {
    const snoozeDuration = Duration(days: 3);
    final title = decision.isForceUpdate
        ? 'Update required'
        : 'Update available';
    switch (_style) {
      case UpdatePresentationStyle.dialog:
        await CheckAppVersion.showUpdateDialog(
          context,
          decision: decision,
          onOpenStore: _openStore,
          title: title,
          adaptive: true,
          snoozeDuration: snoozeDuration,
          showSkipVersion: true,
        );
      case UpdatePresentationStyle.modal:
        await CheckAppVersion.showUpdateModal(
          context,
          decision: decision,
          onOpenStore: _openStore,
          title: title,
          snoozeDuration: snoozeDuration,
          showSkipVersion: true,
        );
      case UpdatePresentationStyle.page:
        await CheckAppVersion.showUpdatePage<void>(
          context,
          decision: decision,
          onOpenStore: _openStore,
          title: title,
        );
      case UpdatePresentationStyle.overlay:
        setState(() => _banner = decision);
    }
  }

  /// A real app opens its page in the store here, for example with the
  /// url_launcher package, and leaves a mandatory notice where it is.
  void _openStore() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _banner = null;
      _status = const StoreOpened();
    });
  }

  void _changeRules(Rules rules) => setState(() {
    _rules = rules;
    _status = const Waiting();
    _banner = null;
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      GateView(
        rules: _rules,
        onRulesChanged: _changeRules,
        style: _style,
        onStyleChanged: (style) => setState(() => _style = style),
        status: _status,
        installedVersion: _installedVersion,
        punches: _punches,
        onGoThrough: _goThrough,
      ),
      if (_banner case final decision?)
        Align(
          alignment: Alignment.topCenter,
          child: UpdateOverlay(
            decision: decision,
            onOpenStore: _openStore,
            onDismiss: () => setState(() => _banner = null),
            snoozeDuration: const Duration(days: 3),
          ),
        ),
    ],
  );
}
