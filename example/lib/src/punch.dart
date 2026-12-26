import 'dart:math';

import 'package:flutter/material.dart';

/// The shapes that conductors punch in the tickets: each had their own.
enum Punch {
  star,
  heart,
  cross,
  moon,
  clover,
  diamond;

  /// The hole, in a square with a side of [size] around the origin.
  Path hole(double size) {
    final path = switch (this) {
      star =>
        Path()..addPolygon([
          for (var i = 0; i < 10; i++)
            Offset.fromDirection(i * pi / 5 - pi / 2, i.isEven ? 0.5 : 0.24),
        ], true),
      heart =>
        Path()
          ..moveTo(0, 0.44)
          ..cubicTo(-0.36, 0.16, -0.48, 0, -0.48, -0.18)
          ..cubicTo(-0.48, -0.46, -0.12, -0.54, 0, -0.26)
          ..cubicTo(0.12, -0.54, 0.48, -0.46, 0.48, -0.18)
          ..cubicTo(0.48, 0, 0.36, 0.16, 0, 0.44)
          ..close(),
      cross =>
        Path()
          ..addRect(const Rect.fromLTRB(-0.46, -0.17, 0.46, 0.17))
          ..addRect(const Rect.fromLTRB(-0.17, -0.46, 0.17, 0.46)),
      moon => Path.combine(
        PathOperation.difference,
        Path()..addOval(const Rect.fromLTRB(-0.46, -0.44, 0.42, 0.44)),
        Path()..addOval(const Rect.fromLTRB(-0.1, -0.56, 0.66, 0.2)),
      ),
      clover =>
        Path()
          ..addOval(
            Rect.fromCircle(center: const Offset(0, -0.21), radius: 0.24),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(-0.22, 0.16), radius: 0.24),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(0.22, 0.16), radius: 0.24),
          ),
      diamond =>
        Path()..addPolygon(const [
          Offset(0, -0.5),
          Offset(0.39, 0),
          Offset(0, 0.5),
          Offset(-0.39, 0),
        ], true),
    };
    return path.transform(Matrix4.diagonal3Values(size, size, 1).storage);
  }
}

/// A strip of paper that keeps the hole of every try.
class PunchedStrip extends StatelessWidget {
  const PunchedStrip({required this.punches, required this.height, super.key});

  final List<Punch> punches;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: punches.isEmpty
          ? null
          : 'Tries so far: ${punches.map((punch) => punch.name).join(', ')}',
      child: Container(
        height: height,
        color: colors.tertiaryContainer,
        alignment: Alignment.center,
        child: punches.isEmpty
            ? Text(
                'Every try punches a hole here',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onTertiaryContainer),
              )
            : TweenAnimationBuilder<double>(
                // A new key starts the animation of the last hole.
                key: ValueKey(punches.length),
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutQuart,
                builder: (context, progress, _) => CustomPaint(
                  size: Size.infinite,
                  painter: _StripPainter(
                    punches: punches,
                    lastHole: progress,
                    color: colors.surface,
                  ),
                ),
              ),
      ),
    );
  }
}

class _StripPainter extends CustomPainter {
  const _StripPainter({
    required this.punches,
    required this.lastHole,
    required this.color,
  });

  final List<Punch> punches;

  /// How much of the last hole is open, from 0 to 1.
  final double lastHole;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.height * 0.72;
    final room = max(1, (size.width - step * 0.4) ~/ step);
    // When the strip is full, the oldest holes leave it.
    final first = max(0, punches.length - room);
    final paint = Paint()..color = color;
    for (var i = first; i < punches.length; i++) {
      canvas
        ..save()
        ..translate(
          step * (i - first + 0.7),
          size.height * (i.isEven ? 0.4 : 0.6),
        )
        // By hand, no two holes are straight in the same way.
        ..rotate(sin(i * 2.4) * 0.45)
        ..drawPath(
          punches[i].hole(
            size.height * 0.46 * (i == punches.length - 1 ? lastHole : 1),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.lastHole != lastHole ||
      old.color != color ||
      old.punches.length != punches.length;
}
