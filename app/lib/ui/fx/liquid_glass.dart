// dsh-pro · 液态玻璃 (Liquid Glass) — the iOS-flavoured surface kit.
//
// One material, four tiers, in the order the screens stack them:
//
// - [LiquidGlassTier.chrome]: the top bar, the floating composer, round buttons.
//   Real frosted blur, because content scrolls behind it.
// - [LiquidGlassTier.sheet]: bottom sheets, menus, the drawer.
// - [LiquidGlassTier.card]: settings cards, approvals, tool groups. A tinted
//   translucency without a blur — the page behind does not move, so a blur
//   would only burn the GPU.
// - [LiquidGlassTier.pill]: chips and capsules inside scrolling lists.
//
// What makes it read as *liquid* rather than "a white box with a shadow":
//
// 1. the tint is a two-stop gradient (cooler at the top edge, warmer at the
//    bottom), so the pane looks bent, not flat;
// 2. a specular sheen runs down the top 40% (light falling on the rim);
// 3. a 0.6dp inner rim, brighter at the top than the bottom — the edge of a
//    real glass bead;
// 4. a soft saturation lift on the blur, so colours behind it come through
//    *more* alive (iOS does the same with `saturate(1.8)`);
// 5. pressed states shrink by 3% and grow a highlight that follows the finger
//    ([LiquidGlassButton]), on a 120ms spring — the "jelly" feel.
//
// Everything here respects the system's 减少动画 / 高对比度 switches: with
// animations off the springs land instantly, with high contrast on the tint goes
// opaque and the sheen stops.
//
// Screens that want the material take [LiquidGlass] (or [LiquidGlassButton]) and
// stay out of the theme's colour slots: the widget reads
// [Theme.of(context).brightness] and, when present, `DshColors.of(context)`
// through [LiquidGlassPalette.of], so a colour change reaches every pane at once.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The four materials. See the file comment for where each one belongs.
enum LiquidGlassTier { chrome, sheet, card, pill }

/// Motion for the liquid-glass screens: iOS-conservative durations and curves.
///
/// Every duration is [of]'d through the context, so 减少动画 turns them into
/// zero without the call sites knowing.
abstract final class LiquidMotion {
  /// Press down, ripple start. Short enough to feel like the finger caused it.
  static const press = Duration(milliseconds: 110);

  /// Release, icon swaps, chip selection.
  static const quick = Duration(milliseconds: 180);

  /// Panels opening inside a page, list items arriving.
  static const standard = Duration(milliseconds: 260);

  /// Sheets, drawers, anything that travels a longer distance.
  static const travel = Duration(milliseconds: 380);

  /// Page pushes. iOS sits around 0.35s; a hair slower reads as calmer.
  static const page = Duration(milliseconds: 420);

  /// A slow ambient breath (a live dot, a listening ring). 2.4s per cycle.
  static const breath = Duration(milliseconds: 2400);

  /// iOS's default ease: fast out of the gate, long soft landing.
  static const curve = Cubic(0.22, 0.61, 0.36, 1.0);

  /// Squeeze: quick in, ease out.
  static const spring = Cubic(0.34, 1.32, 0.64, 1.0);

  /// Exit: a touch faster than the entrance, always.
  static const exit = Cubic(0.4, 0.0, 1.0, 1.0);

  /// Zero when the system asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) {
    final media = MediaQuery.maybeOf(context);
    return media != null && media.disableAnimations ? Duration.zero : duration;
  }

  /// The same for a curve: reduced motion becomes a step.
  static Curve curveOf(BuildContext context, Curve curve) {
    final media = MediaQuery.maybeOf(context);
    return media != null && media.disableAnimations ? const Threshold(0.0) : curve;
  }
}

/// The colours one glass pane is built from. Taken from the theme when it has
/// them, from a neutral iOS palette otherwise (tests, the launch screen).
@immutable
class LiquidGlassPalette {
  const LiquidGlassPalette({
    required this.top,
    required this.bottom,
    required this.rim,
    required this.hairline,
    required this.ink,
    required this.accent,
    required this.shadow,
    required this.opaque,
  });

  /// Tint gradient, top edge → bottom edge.
  final Color top;
  final Color bottom;

  /// Specular rim (the bright inner edge at the top).
  final Color rim;

  /// The 0.6dp outline.
  final Color hairline;

  /// Text and icons drawn on the glass.
  final Color ink;

  /// The one accent: the send button, the selected pill, the live dot.
  final Color accent;

  /// Below the pane. Always soft, never black-black.
  final Color shadow;

  /// High contrast / no-blur fallback: close to opaque.
  final Color opaque;

  static const light = LiquidGlassPalette(
    top: Color(0xF7FFFFFF),
    bottom: Color(0xE8EDF3FF),
    rim: Color(0x9AFFFFFF),
    hairline: Color(0x1F0B1220),
    ink: Color(0xFF0B1220),
    accent: Color(0xFF0A84FF),
    shadow: Color(0x1A0B1220),
    opaque: Color(0xFFF7F9FF),
  );

  static const dark = LiquidGlassPalette(
    top: Color(0xE6343B4C),
    bottom: Color(0xD8272D3A),
    rim: Color(0x66FFFFFF),
    hairline: Color(0x24FFFFFF),
    ink: Color(0xFFF2F5FA),
    accent: Color(0xFF4A9DFF),
    shadow: Color(0x66000000),
    opaque: Color(0xFF141A26),
  );

  /// The palette for [context]: the app's own colours when they are available,
  /// a neutral iOS one in tests and on the launch screen.
  static LiquidGlassPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final base = dark ? LiquidGlassPalette.dark : LiquidGlassPalette.light;
    final surface = scheme.surface;
    return LiquidGlassPalette(
      top: Color.alphaBlend(base.top, surface),
      bottom: Color.alphaBlend(base.bottom, surface),
      rim: base.rim,
      hairline: dark ? base.hairline : scheme.outlineVariant.withValues(alpha: 0.45),
      ink: scheme.onSurface,
      accent: scheme.primary,
      shadow: base.shadow,
      opaque: surface,
    );
  }

  LiquidGlassPalette copyWith({Color? accent, Color? ink}) => LiquidGlassPalette(
    top: top,
    bottom: bottom,
    rim: rim,
    hairline: hairline,
    ink: ink ?? this.ink,
    accent: accent ?? this.accent,
    shadow: shadow,
    opaque: opaque,
  );
}

/// A pane of liquid glass. Gives its child rounded, translucent, refracting
/// material; [tier] decides how much of that is real blur.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.tier = LiquidGlassTier.card,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.accent,
    this.sheen = true,
    this.border = true,
    this.blurSigma,
    this.tintOpacity,
    this.alignment,
    this.width,
    this.height,
  });

  final Widget child;
  final LiquidGlassTier tier;

  /// Corner radius. The squircle look comes from the theme's own clipping; this
  /// is the round-rect that is always applied on top of it.
  final double radius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Overrides the accent used for the sheen and the hairline glow.
  final Color? accent;

  /// The specular highlight down the top edge (off for flat lists).
  final bool sheen;
  final bool border;

  /// Overrides the tier's blur, in logical pixels.
  final double? blurSigma;

  /// Overrides the tint's strength (0 = transparent, 1 = the tier's default).
  final double? tintOpacity;
  final AlignmentGeometry? alignment;
  final double? width;
  final double? height;

  double get _defaultBlur => switch (tier) {
    LiquidGlassTier.chrome => 26,
    LiquidGlassTier.sheet => 32,
    LiquidGlassTier.card => 0,
    LiquidGlassTier.pill => 0,
  };

  double get _defaultTint => switch (tier) {
    LiquidGlassTier.chrome => 0.72,
    LiquidGlassTier.sheet => 0.82,
    LiquidGlassTier.card => 0.62,
    LiquidGlassTier.pill => 0.58,
  };

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final reduceTransparency = media?.highContrast ?? false;
    final palette = LiquidGlassPalette.of(context);
    final sigma = (blurSigma ?? _defaultBlur) * (reduceTransparency ? 0 : 1);
    final tint = ((tintOpacity ?? _defaultTint) * (reduceTransparency ? 1.6 : 1)).clamp(0.0, 1.0).toDouble();
    final radiusValue = BorderRadius.circular(radius);
    final shape = RoundedRectangleBorder(borderRadius: radiusValue);

    Widget pane = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(palette.top.withValues(alpha: tint), palette.opaque),
            Color.alphaBlend(palette.bottom.withValues(alpha: tint), palette.opaque),
          ],
        ),
        shadows: [
          BoxShadow(color: palette.shadow, blurRadius: 24, offset: const Offset(0, 10), spreadRadius: -6),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );

    if (sheen || border) {
      pane = CustomPaint(
        foregroundPainter: _GlassSheenPainter(
          radius: radius,
          palette: palette,
          sheen: sheen && !reduceTransparency,
          border: border,
          accent: accent ?? palette.accent,
        ),
        child: pane,
      );
    }

    if (sigma > 0.5) {
      pane = ClipRRect(
        borderRadius: radiusValue,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
          child: pane,
        ),
      );
    } else {
      pane = ClipRRect(borderRadius: radiusValue, child: pane);
    }

    if (margin != EdgeInsets.zero) pane = Padding(padding: margin, child: pane);
    if (width != null || height != null) {
      pane = SizedBox(width: width, height: height, child: pane);
    }
    if (alignment != null) pane = Align(alignment: alignment!, child: pane);
    return pane;
  }
}

class _GlassSheenPainter extends CustomPainter {
  const _GlassSheenPainter({
    required this.radius,
    required this.palette,
    required this.sheen,
    required this.border,
    required this.accent,
  });

  final double radius;
  final LiquidGlassPalette palette;
  final bool sheen;
  final bool border;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius - 0.5));

    if (sheen) {
      // Light lands on the top edge and fades out by 45% of the height.
      canvas.save();
      canvas.clipRRect(rrect);
      final sheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.45);
      canvas.drawRect(
        sheenRect,
        Paint()
          ..shader = ui.Gradient.linear(
            sheenRect.topCenter,
            sheenRect.bottomCenter,
            [palette.rim.withValues(alpha: 0.55), palette.rim.withValues(alpha: 0.0)],
          ),
      );
      // A second, tighter highlight on the very top 2dp: the wet edge.
      canvas.drawRect(
        Rect.fromLTWH(radius * 0.5, 0, math.max(0.0, size.width - radius), 1.2),
        Paint()..color = palette.rim.withValues(alpha: 0.85),
      );
      canvas.restore();
    }

    if (border) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [
              palette.rim.withValues(alpha: 0.55),
              palette.hairline,
              palette.hairline.withValues(alpha: 0.8),
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_GlassSheenPainter old) =>
      old.palette != palette || old.sheen != sheen || old.border != border || old.radius != radius;
}

/// A glass button that behaves the way an iOS control does: it shrinks under the
/// finger, grows a highlight where it was touched, and springs back on release.
///
/// The highlight is a radial bloom painted over the material — it starts at the
/// touch point (not the centre) and fades as it grows, which is what makes the
/// surface feel like a liquid rather than a card with a scale animation.
class LiquidGlassButton extends StatefulWidget {
  const LiquidGlassButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.radius = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.accent,
    this.enabled = true,
    this.tier = LiquidGlassTier.chrome,
    this.haptic = true,
    this.pressedScale = 0.965,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final bool enabled;
  final LiquidGlassTier tier;
  final bool haptic;
  final double pressedScale;

  @override
  State<LiquidGlassButton> createState() => _LiquidGlassButtonState();
}

class _LiquidGlassButtonState extends State<LiquidGlassButton> with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: LiquidMotion.press,
    reverseDuration: LiquidMotion.quick,
  );
  Offset? _origin;

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down(TapDownDetails details) {
    if (!widget.enabled) return;
    if (widget.haptic) HapticFeedback.selectionClick();
    setState(() => _origin = details.localPosition);
    _press.forward();
  }

  void _up() {
    if (!widget.enabled) return;
    _press.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final scale = reduceMotion
        ? 1.0
        : 1.0 - (1.0 - widget.pressedScale) * _press.value;
    final size = MediaQuery.sizeOf(context);
    return GestureDetector(
      onTapDown: _down,
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      onTap: widget.enabled ? widget.onTap : null,
      onLongPress: widget.enabled ? widget.onLongPress : null,
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) => Transform.scale(
          scale: scale,
          child: Stack(
            children: [
              child!,
              if (_press.value > 0.01 && _origin != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _RipplePainter(
                        origin: _origin!,
                        progress: _press.value,
                        radius: math.max(size.width, 120) * 0.6,
                        color: (widget.accent ?? LiquidGlassPalette.of(context).accent)
                            .withValues(alpha: 0.22),
                        corner: widget.radius,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        child: LiquidGlass(
          tier: widget.tier,
          radius: widget.radius,
          padding: widget.padding,
          accent: widget.accent,
          child: AnimatedOpacity(
            duration: LiquidMotion.of(context, LiquidMotion.quick),
            opacity: widget.enabled ? 1 : 0.45,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter({
    required this.origin,
    required this.progress,
    required this.radius,
    required this.color,
    required this.corner,
  });

  final Offset origin;
  final double progress;
  final double radius;
  final Color color;
  final double corner;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0).toDouble());
    final r = radius * (0.15 + 0.85 * eased);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(corner)));
    canvas.drawCircle(
      origin,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          origin,
          r,
          [color.withValues(alpha: color.a * (1 - eased)), color.withValues(alpha: 0.0)],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.progress != progress || old.origin != origin || old.color != color;
}

/// A segmented control in the iOS idiom: one glass trough, one sliding
/// selection pill, and a spring under the pill so the change reads as movement.
class LiquidSegmented<T> extends StatelessWidget {
  const LiquidSegmented({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.height = 40,
  });

  final List<T> values;
  final List<Widget> labels;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    assert(values.length == labels.length, 'LiquidSegmented: one label per value');
    final index = math.max(0, values.indexOf(selected));
    final palette = LiquidGlassPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final segment = constraints.maxWidth / values.length;
        return LiquidGlass(
          tier: LiquidGlassTier.pill,
          radius: height / 2,
          height: height,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: LiquidMotion.of(context, LiquidMotion.standard),
                curve: LiquidMotion.curveOf(context, LiquidMotion.spring),
                left: segment * index + 3,
                top: 3,
                width: segment - 6,
                height: height - 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(height / 2),
                    border: Border.all(color: palette.accent.withValues(alpha: 0.28), width: 0.8),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, value) in values.indexed)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(value),
                        child: Center(
                          child: DefaultTextStyle.merge(
                            style: TextStyle(
                              color: i == index ? palette.accent : palette.ink.withValues(alpha: 0.72),
                              fontWeight: i == index ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 13.5,
                            ),
                            child: labels[i],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A page route in the liquid-glass idiom: the new page rises 24dp, scales from
/// 0.97 and fades in — the iOS modal-for-a-panel motion, not Android's slide.
Route<T> liquidGlassRoute<T>(Widget page, {String? name, bool fullscreenDialog = true}) =>
    PageRouteBuilder<T>(
      settings: RouteSettings(name: name),
      fullscreenDialog: fullscreenDialog,
      transitionDuration: LiquidMotion.page,
      reverseTransitionDuration: LiquidMotion.travel,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        if (reduce) return child;
        final curved = CurvedAnimation(parent: animation, curve: LiquidMotion.curve, reverseCurve: LiquidMotion.exit);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.035), end: Offset.zero).animate(curved),
            child: ScaleTransition(
              scale: Tween(begin: 0.985, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
