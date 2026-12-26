import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gate_theme.dart';
import 'rules.dart';

/// Three wheels with the numbers of a version, as in a date stamp.
class VersionWheels extends StatelessWidget {
  const VersionWheels({
    required this.label,
    required this.version,
    required this.onChanged,
    super.key,
  });

  final String label;
  final Version version;
  final ValueChanged<Version> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      ExcludeSemantics(
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 3,
        children: [
          for (final (i, name) in const [
            'major',
            'minor',
            'patch',
          ].indexed) ...[
            if (i > 0) const _Dot(),
            _Wheel(
              label: '$label, $name',
              value: version[i],
              onChanged: (value) => onChanged([...version]..[i] = value),
            ),
          ],
        ],
      ),
    ],
  );
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.only(bottom: 24),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

/// A number from 0 to 9: drag it, scroll it, tap the next one, or use the
/// arrow keys.
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  static const _last = 9;
  static const _size = Size(44, 88);

  late final _controller = FixedExtentScrollController(
    initialItem: widget.value,
  );
  bool _hasFocus = false;

  /// Whether the wheel is turning by itself, towards the value it was given:
  /// the numbers that it passes are not a choice of the user.
  bool _isFollowing = false;

  @override
  void didUpdateWidget(_Wheel old) {
    super.didUpdateWidget(old);
    if (!_isFollowing && _controller.selectedItem != widget.value) {
      unawaited(_follow());
    }
  }

  Future<void> _follow() async {
    _isFollowing = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToItem(widget.value);
    } else {
      await _controller.animateToItem(
        widget.value,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutQuart,
      );
    }
    _isFollowing = false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _turn(int steps) {
    final value = (widget.value + steps).clamp(0, _last);
    if (value != widget.value) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = widget.value;
    return Semantics(
      label: widget.label,
      value: '$value',
      increasedValue: value < _last ? '${value + 1}' : null,
      decreasedValue: value > 0 ? '${value - 1}' : null,
      onIncrease: value < _last ? () => _turn(1) : null,
      onDecrease: value > 0 ? () => _turn(-1) : null,
      excludeSemantics: true,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _turn(1),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _turn(-1),
        },
        child: Focus(
          onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
          child: GestureDetector(
            // The number above is one less, and the one below is one more.
            onTapUp: (details) => switch (details.localPosition.dy) {
              < 26 => _turn(-1),
              > 62 => _turn(1),
              _ => null,
            },
            child: Container(
              width: _size.width,
              height: _size.height,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: _hasFocus
                    ? Border.all(color: colors.errorContainer, width: 4)
                    : null,
              ),
              child: ScrollConfiguration(
                behavior: const _DragWithAnything(),
                child: ListWheelScrollView(
                  controller: _controller,
                  physics: const FixedExtentScrollPhysics(),
                  itemExtent: 44,
                  diameterRatio: 1.25,
                  overAndUnderCenterOpacity: 0.45,
                  onSelectedItemChanged: (value) {
                    if (!_isFollowing) widget.onChanged(value);
                  },
                  children: [
                    for (var i = 0; i <= _last; i++)
                      Center(
                        child: Text(
                          '$i',
                          // The wheel has the size of a finger, and its
                          // numbers already are large.
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontFamily: monospace,
                            fontWeight: FontWeight.w700,
                            fontSize: 36,
                            height: 1,
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// By default, a mouse cannot drag what scrolls.
class _DragWithAnything extends ScrollBehavior {
  const _DragWithAnything();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
