// dsh-pro · 启动动画（重构版）：一滴液态玻璃落成图标。
//
// 上游的启动是一条 4.3 秒的小鲸鱼:跃出水面、变成图标、再落回海里。重做版把
// 它换成 iOS 那种"很快、很轻、一个动作"的开场:**一滴玻璃从虚焦里聚拢、落定,
// 高光从左边扫过去,字标在下面浮起来,然后整层交给页面**。总长 2.6 秒,
// 比原来短一半,因为手机上没人愿意等动画演完。
//
// 时间线(progress 0→1,总长 [GlassLaunch.total]):
//
// | 0.00–0.20 | 背后那团冷光淡入,画面从灰底亮起来 |
// | 0.06–0.42 | 水滴从 0.86 倍、14px 虚焦聚拢到 1.0 倍实焦 |
// | 0.30–0.50 | 玻璃珠弹进来,越过一点点回位 |
// | 0.40–0.62 | 一道高光从左上扫到右下(只在玻璃内部) |
// | 0.50–0.74 | 字标 dsh-pro 上浮 8dp 淡入 |
// | 0.86–1.00 | 图标落进系统的图标方框([cover]),和系统启动画面对齐 |
//
// 减少动画时不画这一层(见 launch_overlay.dart):系统图标直接就是终点。

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../ui/shell/brand_glyph.g.dart';

/// The重构版 launch motion: its length, and the keys the overlay's tests look for.
abstract final class GlassLaunch {
  /// 0 → 1 over this long. Half of the old whale motion (4.3s): an opener, not a show.
  static const total = Duration(milliseconds: 2600);

  /// The glyph's own square, in the launcher's 108 grid (see brand_glyph.g.dart).
  static const grid = 108.0;

  /// Where the mark sits vertically, as a fraction of the layer's height (the
  /// system icon is a little above centre; the wordmark goes under it).
  static const centreY = 0.46;

  /// The wordmark under the droplet.
  static const wordmark = 'dsh-pro';
}

/// What the painter needs that does not come from the animation: which way the
/// theme goes, and where the system icon square is (null: nothing measured yet).
@immutable
class GlassLaunchScene {
  const GlassLaunchScene({required this.dark, this.cover});

  final bool dark;

  /// The system's launch icon square in logical pixels, when it is known: the
  /// drop lands inside it, so the hand-over has no jump.
  final Rect? cover;
}

/// Paints one frame of the launch motion: backdrop, glow, the assembling
/// droplet, its bead, the specular sweep, the wordmark, and the landing.
class GlassLaunchPainter extends CustomPainter {
  GlassLaunchPainter({required this.scene, required this.progress});

  final GlassLaunchScene scene;

  /// 0 → 1 over [GlassLaunch.total].
  final double progress;

  // The palette the light theme uses (the dark one swaps the two ends).
  static const _lightTop = Color(0xFFF7F9FF);
  static const _lightBottom = Color(0xFFE9EEF9);
  static const _darkTop = Color(0xFF0B0F16);
  static const _darkBottom = Color(0xFF000000);
  static const _inkLight = Color(0xFF0B1220);
  static const _inkDark = Color(0xFFF2F5FA);

  /// Progress inside [a, b], normalised to 0..1 (and clamped outside).
  static double span(double p, double a, double b) => ((p - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final centre = Offset(size.width / 2, size.height * GlassLaunch.centreY);
    // Where the icon ends up: the system's square when it is known, else a
    // 160dp square on the same centre.
    final cover = scene.cover ?? Rect.fromCenter(center: centre, width: 160, height: 160);
    final landing = Curves.easeOutCubic.transform(span(p, 0.86, 1.0));

    // ── 1. the page under the mark ─────────────────────────────────────────
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          scene.dark ? [_darkTop, _darkBottom] : [_lightTop, _lightBottom],
        ),
    );

    // ── 2. the cold glow behind the glass ──────────────────────────────────
    final glow = span(p, 0.0, 0.20) * (1 - span(p, 0.90, 1.0)) * 0.55;
    if (glow > 0.01) {
      final radius = size.shortestSide * 0.46 * (0.82 + 0.18 * Curves.easeOut.transform(span(p, 0.0, 0.5)));
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(centre, radius, [
            const Color(0xFF7FB4FF).withValues(alpha: glow * 0.55),
            const Color(0xFF7FB4FF).withValues(alpha: 0.0),
          ]),
      );
    }

    // ── 3. the droplet: gather, then settle ────────────────────────────────
    final gather = Curves.easeOutCubic.transform(span(p, 0.06, 0.42));
    final scaleFrom = 0.86 + 0.14 * gather;
    final blur = (1 - gather) * 14.0;
    // The last stretch moves the mark from the middle of the page into the
    // system's icon square, so the hand-over does not jump.
    final startSide = math.min(size.shortestSide * 0.34, 168.0) * scaleFrom;
    final side = ui.lerpDouble(startSide, math.min(cover.width, cover.height), landing)!;
    final target = landing > 0 ? Offset.lerp(centre, cover.center, landing)! : centre;
    final s = side / GlassLaunch.grid;

    canvas.save();
    canvas.translate(target.dx - GlassLaunch.grid * s / 2, target.dy - GlassLaunch.grid * s / 2);
    canvas.scale(s);
    final glyphPaint = Paint()
      ..shader = scene.dark ? BrandGlyph.tailDark : BrandGlyph.tailLight
      ..maskFilter = blur > 0.2 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
    canvas.drawPath(BrandGlyph.body, glyphPaint);
    canvas.drawPath(BrandGlyph.fin, Paint()..shader = scene.dark ? BrandGlyph.finDark : BrandGlyph.finLight);
    canvas.drawPath(BrandGlyph.belly, Paint()..shader = scene.dark ? BrandGlyph.bellyDark : BrandGlyph.bellyLight);

    // ── 4. the bead, with a small overshoot ────────────────────────────────
    final bead = span(p, 0.30, 0.50);
    if (bead > 0) {
      final pop = Curves.easeOutBack.transform(bead);
      canvas.save();
      canvas.translate(76, 36);
      canvas.scale(pop);
      canvas.translate(-76, -36);
      canvas.drawPath(
        BrandGlyph.bubble,
        Paint()
          ..shader = scene.dark ? BrandGlyph.bubbleDark : BrandGlyph.bubbleLight
          ..maskFilter = blur > 0.2 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
      );
      canvas.restore();
    }

    // ── 5. the specular sweep, inside the glass only ───────────────────────
    final sweep = span(p, 0.40, 0.62);
    if (sweep > 0 && sweep < 1) {
      canvas.save();
      canvas.clipPath(BrandGlyph.body);
      final band = 26.0 + 34.0 * sweep;
      final head = 20.0 + (GlassLaunch.grid + 40) * Curves.easeInOut.transform(sweep);
      canvas.translate(head - band, -band);
      canvas.rotate(0.42);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, band, GlassLaunch.grid * 1.8),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(band, 0), [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.42 * math.sin(math.pi * sweep)),
            Colors.white.withValues(alpha: 0.0),
          ]),
      );
      canvas.restore();
    }
    canvas.restore(); // glyph transform

    // ── 6. the wordmark ────────────────────────────────────────────────────
    final word = span(p, 0.50, 0.74);
    if (word > 0 && landing < 1) {
      final rise = (1 - Curves.easeOutCubic.transform(word)) * 8;
      final painter = TextPainter(
        text: TextSpan(
          text: GlassLaunch.wordmark,
          style: TextStyle(
            color: (scene.dark ? _inkDark : _inkLight).withValues(alpha: word * (1 - landing)),
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final top = target.dy + startSide / 2 + 18 + rise;
      painter.paint(canvas, Offset(size.width / 2 - painter.width / 2, top));
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(GlassLaunchPainter old) => old.progress != progress || old.scene != scene;
}
