// dsh-pro · 阿念, the glass whale girl — the app's drawn character.
//
// She is the redesign's 虚拟人物: a bust inside a pane of liquid glass, drawn with
// paths instead of sprites, so she costs one raster per size and nothing to
// ship. Her whole state comes from a single repeating controller:
//
// | 6s cycle | what moves |
// |---|---|
// | 0.00–0.50 | breathing: the bust rises 1.5% and the hair settles back |
// | 0.10–0.90 | the tail behind her sways ±4° (a slow, 6s sine, not a loop seam) |
// | 0.30–0.42 | one blink: the lids close over 120ms and open again |
// | 0.00–1.00 | two bubbles rise and fade, offset by half a cycle |
//
// Callers pick a size and, on the companion page, a mood. 减少动画 stops the
// clock at a calm frame; nothing here loops on its own outside a visible widget.
//
// The palette is taken from the theme when it is available ([DshColors]), and
// falls back to the liquid-glass blues otherwise — a character is the one place
// that gets to keep a colour of her own.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// How she is feeling, which picks the eye shape and the pace of the breath.
enum GlassCompanionMood {
  /// Idle: level gaze, slow breath.
  calm,

  /// Listening: eyes a little wider, ears up.
  listening,

  /// Thinking: eyes half closed, one bubble more.
  thinking,

  /// Happy: closed happy eyes, a quicker breath.
  happy,

  /// Asleep: lids shut, breath slow and deep, no bubbles.
  asleep,
}

/// 阿念 in a glass medallion. [size] is the medallion's side.
class GlassCompanionAvatar extends StatefulWidget {
  const GlassCompanionAvatar({
    super.key,
    this.size = 32,
    this.mood = GlassCompanionMood.calm,
    this.live = true,
  });

  final double size;
  final GlassCompanionMood mood;

  /// False draws the resting frame only (long lists, screenshots, tests).
  final bool live;

  @override
  State<GlassCompanionAvatar> createState() => _GlassCompanionAvatarState();
}

class _GlassCompanionAvatarState extends State<GlassCompanionAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.live) _clock.repeat();
  }

  @override
  void didUpdateWidget(GlassCompanionAvatar old) {
    super.didUpdateWidget(old);
    if (widget.live && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!widget.live && _clock.isAnimating) {
      _clock.stop();
      _clock.value = 0.28; // eyes open, hair settled
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final palette = LiquidGlassPalette.of(context);
    final painter = _CompanionPainter(mood: widget.mood, palette: palette, scheme: Theme.of(context).colorScheme);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) => CustomPaint(
          painter: painter..t = widget.live && !reduce ? _clock.value : 0.28,
          size: Size.square(widget.size),
        ),
      ),
    );
  }
}

class _CompanionPainter extends CustomPainter {
  _CompanionPainter({required this.mood, required this.palette, required this.scheme});

  final GlassCompanionMood mood;
  final LiquidGlassPalette palette;
  final ColorScheme scheme;

  /// Where the 6s cycle is, 0..1.
  double t = 0.28;

  static const _tailHue = Color(0xFF3E74D6);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final centre = Offset(size.width / 2, size.height / 2);
    final phase = 2 * math.pi * t;

    // ── the medallion: liquid glass, tinted like the page ───────────────────
    final glass = Rect.fromCircle(center: centre, radius: s / 2);
    canvas.save();
    canvas.clipPath(Path()..addOval(glass));
    canvas.drawRect(
      glass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(const Color(0xFF9EC8FF).withValues(alpha: 0.55), palette.opaque),
            Color.alphaBlend(const Color(0xFF4C7BE0).withValues(alpha: 0.42), palette.opaque),
          ],
        ).createShader(glass),
    );

    // ── the tail behind her, swaying on the same 6s clock ───────────────────
    canvas.save();
    canvas.translate(centre.dx + s * 0.10, centre.dy + s * 0.16);
    canvas.rotate(math.sin(phase) * 0.07);
    final tail = Path()
      ..moveTo(0, 0)
      ..cubicTo(s * 0.20, -s * 0.06, s * 0.34, -s * 0.16, s * 0.30, -s * 0.30)
      ..cubicTo(s * 0.24, -s * 0.20, s * 0.12, -s * 0.16, 0, -s * 0.14)
      ..close()
      ..moveTo(0, 0)
      ..cubicTo(-s * 0.02, -s * 0.10, s * 0.02, -s * 0.22, s * 0.10, -s * 0.30)
      ..cubicTo(s * 0.06, -s * 0.18, s * 0.04, -s * 0.08, 0, 0)
      ..close();
    canvas.drawPath(
      tail,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_tailHue.withValues(alpha: 0.55), _tailHue.withValues(alpha: 0.18)],
        ).createShader(Rect.fromLTWH(-s * 0.1, -s * 0.35, s * 0.5, s * 0.4)),
    );
    canvas.restore();

    // ── the bust: shoulders, neck, head, all one breathing transform ────────
    final breath = math.sin(phase * (mood == GlassCompanionMood.asleep ? 0.5 : 1.0));
    canvas.save();
    canvas.translate(centre.dx, centre.dy + breath * s * 0.012);

    // shoulders (a rounded trapezoid: the body of a bust)
    final shoulders = Path()
      ..moveTo(-s * 0.30, s * 0.42)
      ..cubicTo(-s * 0.30, s * 0.16, -s * 0.16, s * 0.08, 0, s * 0.08)
      ..cubicTo(s * 0.16, s * 0.08, s * 0.30, s * 0.16, s * 0.30, s * 0.42)
      ..close();
    canvas.drawPath(
      shoulders,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(const Color(0xFFDDEBFF).withValues(alpha: 0.92), palette.opaque),
            Color.alphaBlend(const Color(0xFF8FB4F0).withValues(alpha: 0.85), palette.opaque),
          ],
        ).createShader(Rect.fromLTWH(-s * 0.3, s * 0.08, s * 0.6, s * 0.34)),
    );

    // hair behind the face: two locks, the left one longer
    final hairPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0xFF3C63C8), scheme.primary.withValues(alpha: 0.9)],
      ).createShader(Rect.fromCircle(center: centre, radius: s * 0.45));
    final hair = Path()
      ..moveTo(-s * 0.235, s * 0.30)
      ..cubicTo(-s * 0.32, s * 0.02, -s * 0.24, -s * 0.26, 0, -s * 0.30)
      ..cubicTo(s * 0.24, -s * 0.26, s * 0.32, s * 0.02, s * 0.235, s * 0.30)
      ..cubicTo(s * 0.20, s * 0.12, s * 0.16, -s * 0.16, 0, -s * 0.18)
      ..cubicTo(-s * 0.16, -s * 0.16, -s * 0.20, s * 0.12, -s * 0.235, s * 0.30)
      ..close();
    canvas.drawPath(hair, hairPaint);
    // the sheen on her hair: the same specular idea as the glass panes
    canvas.drawPath(
      hair,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.42), Colors.white.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: centre, radius: s * 0.45)),
    );

    // face
    final face = Rect.fromCenter(center: Offset(0, -s * 0.05), width: s * 0.40, height: s * 0.42);
    canvas.drawOval(face, Paint()..color = const Color(0xFFF6E9E2));
    canvas.drawOval(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.35), Colors.transparent],
        ).createShader(face),
    );

    // ── eyes: the blink lives here ─────────────────────────────────────────
    final blink = _blink(t);
    final eyePaint = Paint()..color = const Color(0xFF20344F);
    for (final dx in [-1.0, 1.0]) {
      final eyeCentre = Offset(dx * s * 0.085, -s * 0.055);
      switch (mood) {
        case GlassCompanionMood.happy:
          // ^ ^ — a happy closed eye
          canvas.drawPath(
            Path()
              ..moveTo(eyeCentre.dx - s * 0.045, eyeCentre.dy + s * 0.01)
              ..quadraticBezierTo(eyeCentre.dx, eyeCentre.dy - s * 0.035, eyeCentre.dx + s * 0.045, eyeCentre.dy + s * 0.01),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.022
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF20344F),
          );
        case GlassCompanionMood.asleep:
          canvas.drawPath(
            Path()
              ..moveTo(eyeCentre.dx - s * 0.045, eyeCentre.dy)
              ..quadraticBezierTo(eyeCentre.dx, eyeCentre.dy + s * 0.025, eyeCentre.dx + s * 0.045, eyeCentre.dy),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.02
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF20344F),
          );
        case GlassCompanionMood.calm:
        case GlassCompanionMood.listening:
        case GlassCompanionMood.thinking:
          final open = (mood == GlassCompanionMood.thinking ? 0.7 : 1.0) * (1 - blink * 0.94);
          final height = s * 0.055 * open;
          if (height <= s * 0.004) {
            canvas.drawLine(
              Offset(eyeCentre.dx - s * 0.04, eyeCentre.dy),
              Offset(eyeCentre.dx + s * 0.04, eyeCentre.dy),
              Paint()
                ..strokeWidth = s * 0.016
                ..strokeCap = StrokeCap.round
                ..color = const Color(0xFF20344F),
            );
          } else {
            canvas.drawOval(
              Rect.fromCenter(center: eyeCentre, width: s * 0.075, height: height),
              eyePaint,
            );
            // the catchlight: what makes a drawn eye look alive
            canvas.drawCircle(
              Offset(eyeCentre.dx + s * 0.018, eyeCentre.dy - height * 0.18),
              s * 0.012,
              Paint()..color = Colors.white.withValues(alpha: 0.85),
            );
          }
      }
    }

    // blush
    for (final dx in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(dx * s * 0.135, s * 0.015),
        s * 0.035,
        Paint()..color = const Color(0xFFE79A9A).withValues(alpha: 0.32),
      );
    }

    canvas.restore(); // bust

    // ── bubbles: two, half a cycle apart, gone when she sleeps ─────────────
    if (mood != GlassCompanionMood.asleep) {
      for (var i = 0; i < 2; i++) {
        final p = (t + i * 0.5) % 1.0;
        final rise = s * 0.30 * CurveTween(curve: Curves.easeOutCubic).transform(p);
        final fade = (1 - p).clamp(0.0, 1.0).toDouble();
        final offset = Offset(centre.dx + s * (0.26 + 0.05 * i) * (i == 0 ? 1 : -1), centre.dy + s * 0.22 - rise);
        canvas.drawCircle(
          offset,
          s * (0.016 + 0.012 * (1 - p)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.008
            ..color = Colors.white.withValues(alpha: 0.5 * fade),
        );
      }
    }

    // ── the rim light on the medallion ─────────────────────────────────────
    canvas.drawCircle(
      centre,
      s / 2 - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  /// One blink per cycle: 0 outside 0.30–0.42, a smooth close-and-open inside.
  static double _blink(double t) {
    const start = 0.30;
    const span = 0.12;
    if (t < start || t > start + span) return 0;
    final k = (t - start) / span;
    return k < 0.5 ? Curves.easeIn.transform(k * 2) : Curves.easeOut.transform((1 - k) * 2);
  }

  @override
  bool shouldRepaint(_CompanionPainter old) => old.t != t || old.mood != mood || old.palette != palette;
}
