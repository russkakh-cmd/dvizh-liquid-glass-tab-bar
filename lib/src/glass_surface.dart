import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart' as lgr;

/// The bar's smoky glass surface, with softly fading upper and lower highlights.
class GlassSurface extends StatelessWidget {
  /// Creates the surface; it expands to its constraints.
  const GlassSurface({super.key, required this.radius});

  /// Corner radius of the bar.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = lgr.LiquidRoundedSuperellipse(borderRadius: radius);
    return CustomPaint(
      // The shadow is painted separately and only OUTSIDE the shape: a
      // BoxShadow fills the whole shape and would darken the clear glass.
      painter: _OutsideShadowPainter(radius: radius),
      child: CustomPaint(
        foregroundPainter: _EdgeHighlights(shape: shape, dark: dark),
        child: lgr.LiquidGlass.withOwnLayer(
          shape: shape,
          settings: lgr.LiquidGlassSettings(
            glassColor: dark
                ? const Color(0xFF373737).withValues(alpha: 0.20)
                : const Color(0xFFE2E2E2).withValues(alpha: 0.38),
            // Wide edge refraction band — the "iOS 26" look on a large panel.
            thickness: 32,
            // Light frost: content behind is recognisable as silhouettes.
            blur: 4.5,
            // The shader boosts saturation after tinting; on a dark bar 1.8
            // makes colourful content glow.
            saturation: dark ? 1.0 : 1.1,
            lightIntensity: dark ? 0.04 : 0.25,
            ambientStrength: 0.10,
          ),
          child: dark
              // On black the native bar is dark gray, not black.
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    // Also makes up for the dark tint, which no longer
                    // lightens the glass on black.
                    color: Colors.white.withValues(alpha: 0.085),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: const SizedBox.expand(),
                )
              : const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _OutsideShadowPainter extends CustomPainter {
  const _OutsideShadowPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outline = lgr.LiquidRoundedSuperellipse(borderRadius: radius)
        .getOuterPath(rect);
    // Clip away the shape itself: only the outside remains.
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(rect.inflate(radius + 48)),
      outline,
    );
    const soft = BoxShadow(
      color: Color(0x24000000), // black 14 %
      blurRadius: 20,
      offset: Offset(0, 8),
    );
    canvas
      ..save()
      ..clipPath(outside)
      ..drawPath(outline.shift(soft.offset), soft.toPaint())
      ..restore();
  }

  @override
  bool shouldRepaint(_OutsideShadowPainter old) => old.radius != radius;
}

class _EdgeHighlights extends CustomPainter {
  _EdgeHighlights({required this.shape, required this.dark});

  final lgr.LiquidRoundedSuperellipse shape;
  final bool dark;
  final _top = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  final _bottom = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  Size? _size;
  late Path _outline;
  late Rect _upper;
  late Rect _lower;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (_size != size) {
      _size = size;
      final bounds = (Offset.zero & size).deflate(0.6);
      _outline = shape.getOuterPath(bounds);
      final band = size.height * 0.24;
      _upper = Rect.fromLTWH(0, 0, size.width, band);
      _lower = Rect.fromLTWH(0, size.height - band, size.width, band);
      _top.shader = _light(dark ? 0.22 : 0.36).createShader(bounds);
      _bottom.shader = _light(dark ? 0.16 : 0.26).createShader(bounds);
    }
    canvas
      ..save()
      ..clipRect(_upper)
      ..drawPath(_outline, _top)
      ..restore()
      ..save()
      ..clipRect(_lower)
      ..drawPath(_outline, _bottom)
      ..restore();
  }

  static LinearGradient _light(double alpha) => LinearGradient(
    colors: [
      const Color(0x00FFFFFF),
      Colors.white.withValues(alpha: alpha),
      Colors.white.withValues(alpha: alpha),
      const Color(0x00FFFFFF),
    ],
    stops: const [0.04, 0.27, 0.73, 0.96],
  );

  @override
  bool shouldRepaint(covariant _EdgeHighlights oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.dark != dark;
}
