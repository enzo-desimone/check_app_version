import 'package:check_app_version/check_app_version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gate_theme.dart';
import 'rules.dart';

/// What to copy to have the same gate in another app.
class CodePanel extends StatelessWidget {
  const CodePanel({
    required this.rules,
    required this.style,
    required this.gutter,
    super.key,
  });

  final Rules rules;
  final UpdatePresentationStyle style;
  final double gutter;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.inverseSurface,
    child: Padding(
      padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _Code(title: 'version.json, on your server', code: rules.toJson()),
          _Code(title: 'The gate, in your app', code: _dart),
        ],
      ),
    ),
  );

  String get _dart =>
      '''
UpdateGate(
  source: 'https://example.com/version.json',
  style: UpdatePresentationStyle.${style.name},
  snoozeDuration: const Duration(days: 3),
  showSkipVersion: true,
  onOpenStore: openStore,
  child: const HomePage(),
)''';
}

class _Code extends StatelessWidget {
  const _Code({required this.title, required this.code});

  final String title;
  final String code;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.brightness == Brightness.light
        ? Theme.of(context).colorScheme.onPrimary
        : Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: color),
              ),
            ),
            _CopyButton(subject: title, text: code, color: color),
          ],
        ),
        SelectableText(
          code,
          style: TextStyle(
            fontFamily: monospace,
            fontFeatures: noLigatures,
            fontWeight: FontWeight.w500,
            fontSize: 13,
            height: 1.55,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({
    required this.subject,
    required this.text,
    required this.color,
  });

  /// Read by screen readers, as there is more than one button.
  final String subject;
  final String text;
  final Color color;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _isCopied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _isCopied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    final label = _isCopied ? 'Copied' : 'Copy';
    return TextButton.icon(
      onPressed: _copy,
      style: TextButton.styleFrom(foregroundColor: widget.color),
      icon: Icon(_isCopied ? Icons.check : Icons.copy, size: 18),
      label: Text(label, semanticsLabel: '$label ${widget.subject}'),
    );
  }
}
