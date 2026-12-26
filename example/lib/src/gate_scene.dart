import 'dart:math';

import 'package:flutter/material.dart';

import 'gate_status.dart';
import 'gate_theme.dart';

/// The gate, with a ticket that goes in the slot and the flaps that open.
class GateScene extends StatefulWidget {
  const GateScene({
    required this.status,
    required this.version,
    required this.height,
    super.key,
  });

  final GateStatus status;

  /// The version of the app: it is written on the ticket.
  final String version;
  final double height;

  @override
  State<GateScene> createState() => _GateSceneState();
}

class _GateSceneState extends State<GateScene> with TickerProviderStateMixin {
  /// 0: the ticket is above the slot. 1: it is inside.
  late final _ticket = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 420),
  );

  /// 0: the flaps are shut. 1: they are open.
  late final _flaps = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    reverseDuration: const Duration(milliseconds: 240),
  );

  /// The knock of the flaps against who tries to go through.
  late final _knock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  /// The hole stays in the ticket until the next try.
  Checked? _last;

  @override
  void didUpdateWidget(GateScene old) {
    super.didUpdateWidget(old);
    if (old.status == widget.status) return;
    final isStill = MediaQuery.disableAnimationsOf(context);
    void run(AnimationController controller, {required bool forward}) {
      if (isStill) {
        controller.value = forward ? 1 : 0;
      } else {
        forward ? controller.forward() : controller.reverse();
      }
    }

    switch (widget.status) {
      case Waiting():
        _last = null;
        run(_ticket, forward: false);
        run(_flaps, forward: false);
      case Checking():
        run(_ticket, forward: true);
        run(_flaps, forward: false);
      case final Checked checked:
        _last = checked;
        run(_ticket, forward: false);
        if (checked.decision.isForceUpdate) {
          if (!isStill) _knock.forward(from: 0);
        } else {
          run(_flaps, forward: true);
        }
      case StoreOpened():
        break;
    }
  }

  @override
  void dispose() {
    _ticket.dispose();
    _flaps.dispose();
    _knock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRect(
      child: CustomPaint(
        size: Size(double.infinity, widget.height),
        painter: _GatePainter(
          version: widget.version,
          last: _last,
          isChecking: widget.status is Checking,
          ticket: CurvedAnimation(
            parent: _ticket,
            curve: Curves.easeInQuad,
            reverseCurve: Curves.easeInQuart,
          ),
          flaps: CurvedAnimation(
            parent: _flaps,
            curve: Curves.easeOutQuart,
            reverseCurve: Curves.easeIn,
          ),
          knock: _knock,
          colors: Theme.of(context).colorScheme,
        ),
      ),
    ),
  );
}

/// Draws in a hall that is always 220 units high.
class _GatePainter extends CustomPainter {
  _GatePainter({
    required this.version,
    required this.last,
    required this.isChecking,
    required this.ticket,
    required this.flaps,
    required this.knock,
    required this.colors,
  }) : super(repaint: Listenable.merge([ticket, flaps, knock]));

  static const _height = 220.0;
  static const _floor = 198.0;
  static const _cabinetTop = 74.0;
  static const _cabinetWidth = 60.0;
  static const _passage = 168.0;

  final String version;
  final Checked? last;
  final bool isChecking;
  final Animation<double> ticket;
  final Animation<double> flaps;
  final Animation<double> knock;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / _height;
    final width = size.width / unit;
    canvas.scale(unit);

    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, width, _height),
        Paint()..color = colors.inverseSurface,
      )
      ..translate(width / 2, 0);

    // The other gates of the station are out of service.
    const pitch = _passage + _cabinetWidth;
    for (var x = pitch; x - pitch / 2 < width / 2; x += pitch) {
      for (final side in [-1, 1]) {
        _paintFlaps(canvas, center: side * x, open: 0, inService: false);
        _paintCabinet(canvas, center: side * (x + pitch / 2), lamp: null);
      }
    }

    _paintTrain(canvas);
    // A knock that fades away.
    final push = sin(knock.value * pi * 5) * (1 - knock.value) * 7;
    _paintFlaps(canvas, center: 0, open: flaps.value, push: push);

    // The ticket goes behind the front of the cabinet, through the slot.
    const slot = Offset(-pitch / 2, _cabinetTop);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-width, -40, width, slot.dy + 6));
    _paintTicket(canvas, slot);
    canvas.restore();

    _paintCabinet(canvas, center: slot.dx, lamp: null, hasSlot: true);
    _paintCabinet(
      canvas,
      center: -slot.dx,
      lamp: switch (last) {
        null => _Lamp.ready,
        _ when isChecking => _Lamp.ready,
        Checked(decision: final decision) when decision.isForceUpdate =>
          _Lamp.stop,
        _ => _Lamp.go,
      },
    );

    canvas.drawRect(
      Rect.fromLTRB(-width / 2, _floor, width / 2, _height),
      Paint()..color = colors.surface,
    );
  }

  /// Behind the gate there is what everybody wants: the app.
  void _paintTrain(Canvas canvas) {
    final body = Paint()..color = colors.surface;
    final dark = Paint()..color = colors.inverseSurface;
    final light = Paint()..color = colors.tertiaryContainer;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTRB(-66, 26, 66, 180),
          topLeft: const Radius.circular(26),
          topRight: const Radius.circular(26),
          bottomLeft: const Radius.circular(12),
          bottomRight: const Radius.circular(12),
        ),
        body,
      )
      ..drawRRect(_rounded(const Rect.fromLTRB(-34, 36, 34, 56), 5), dark)
      ..drawRRect(_rounded(const Rect.fromLTRB(-52, 64, 52, 116), 10), dark)
      ..drawRect(const Rect.fromLTRB(-1.5, 64, 1.5, 116), body);
    for (final side in [-1.0, 1.0]) {
      canvas
        ..drawCircle(Offset(side * 42, 142), 9, light)
        ..drawRect(
          Rect.fromCenter(center: Offset(side * 40, 189), width: 9, height: 22),
          body,
        );
    }
    _text(
      'Your app',
      size: 12.5,
      color: colors.tertiaryContainer,
    ).paintCentered(canvas, const Offset(0, 46));
  }

  void _paintFlaps(
    Canvas canvas, {
    required double center,
    required double open,
    double push = 0,
    bool inService = true,
  }) {
    // Open flaps still show their edge, out of the cabinet.
    final width = (_passage / 2 - 2) * (1 - open * 0.93);
    final paint = Paint()
      ..color = inService
          ? colors.errorContainer
          : Color.lerp(colors.inverseSurface, colors.surface, 0.22)!;
    for (final side in [-1.0, 1.0]) {
      final edge = center + side * _passage / 2;
      canvas.drawRRect(
        _rounded(
          Rect.fromLTRB(
            min(edge, edge - side * (width + side * push)),
            100,
            max(edge, edge - side * (width + side * push)),
            184,
          ),
          5,
        ),
        paint,
      );
    }
  }

  void _paintCabinet(
    Canvas canvas, {
    required double center,
    required _Lamp? lamp,
    bool hasSlot = false,
  }) {
    final isOurs = hasSlot || lamp != null;
    final front = Paint()
      ..color = isOurs
          ? colors.tertiaryContainer
          : Color.lerp(colors.inverseSurface, colors.tertiaryContainer, 0.35)!;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(
          center - _cabinetWidth / 2,
          _cabinetTop,
          center + _cabinetWidth / 2,
          _floor,
        ),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      ),
      front,
    );
    if (hasSlot) {
      canvas.drawRRect(
        _rounded(
          Rect.fromCenter(
            center: Offset(center, _cabinetTop + 9),
            width: 46,
            height: 5,
          ),
          2.5,
        ),
        Paint()..color = colors.onTertiaryContainer,
      );
    }
    if (lamp != null) lamp.paint(canvas, Offset(center, 100), colors);
  }

  void _paintTicket(Canvas canvas, Offset slot) {
    const size = Size(112, 54);
    final isRefused = !isChecking && (last?.decision.isForceUpdate ?? false);
    final isUsed = !isChecking && last != null;
    canvas
      ..save()
      ..translate(slot.dx, slot.dy - 38 + ticket.value * 74)
      // It straightens up before it goes in.
      ..rotate((isUsed ? 0.07 : -0.09) * (1 - min(1, ticket.value * 3)));
    final outline = _rounded(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width,
        height: size.height,
      ),
      6,
    );
    var card = Path()..addRRect(outline);
    if (last case final last? when isUsed) {
      card = Path.combine(
        PathOperation.difference,
        card,
        last.punch.hole(17).shift(const Offset(40, -11)),
      );
    }
    canvas.drawPath(
      card,
      Paint()
        ..color = isRefused ? colors.errorContainer : colors.tertiaryContainer,
    );
    final ink = isRefused
        ? colors.onErrorContainer
        : colors.onTertiaryContainer;
    // A long version, such as 12.10.3, gets smaller type.
    final number = _text(
      version,
      size: min(25, 25 * 7 / max(1, version.length) * 0.8),
      color: ink,
      family: monospace,
      weight: FontWeight.w700,
    );
    number.paint(canvas, Offset(-size.width / 2 + 10, -10 - number.height / 2));
    final label = _text('Installed', size: 11, color: ink);
    label.paint(canvas, Offset(-size.width / 2 + 10, 8));
    canvas.restore();
  }

  static RRect _rounded(Rect rect, double radius) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  static TextPainter _text(
    String text, {
    required double size,
    required Color color,
    String family = 'Libre Franklin',
    FontWeight weight = FontWeight.w800,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family,
        fontFeatures: noLigatures,
        fontWeight: weight,
        fontSize: size,
        letterSpacing: family == monospace ? -0.8 : 0,
        height: 1.1,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_GatePainter old) =>
      old.version != version ||
      old.last != last ||
      old.isChecking != isChecking ||
      old.colors != colors;
}

/// The sign on the cabinet. Its shape is enough to tell, without the color.
enum _Lamp {
  ready,
  go,
  stop;

  void paint(Canvas canvas, Offset center, ColorScheme colors) {
    final ink = colors.onTertiaryContainer;
    canvas.drawCircle(
      center,
      17,
      Paint()
        ..color = switch (this) {
          ready => ink.withValues(alpha: 0.14),
          go => ink,
          stop => colors.errorContainer,
        },
    );
    final sign = Paint()
      ..color = switch (this) {
        ready => ink,
        go => colors.tertiaryContainer,
        stop => colors.onErrorContainer,
      }
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    switch (this) {
      case ready:
        canvas.drawCircle(center, 3, sign..style = PaintingStyle.fill);
      case go:
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy + 8)
            ..lineTo(center.dx, center.dy - 8)
            ..moveTo(center.dx - 6.5, center.dy - 2)
            ..lineTo(center.dx, center.dy - 8.5)
            ..lineTo(center.dx + 6.5, center.dy - 2),
          sign,
        );
      case stop:
        canvas.drawLine(
          center.translate(-7.5, 0),
          center.translate(7.5, 0),
          sign,
        );
    }
  }
}

extension on TextPainter {
  void paintCentered(Canvas canvas, Offset center) =>
      paint(canvas, center - Offset(width / 2, height / 2));
}
