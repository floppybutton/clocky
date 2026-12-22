import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'clocky_theme.dart';

/// Full-screen Twilight / Morning Mist gradient canvas backdrop.
class ClockyBackdrop extends StatelessWidget {
  const ClockyBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.canvasTop, p.canvasMid, p.canvasBottom],
        ),
      ),
      child: child,
    );
  }
}

/// Frosted acrylic glass bento card with soft sheen and hairline border.
class AcrylicCard extends StatelessWidget {
  const AcrylicCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.acrylicFillTop, p.acrylicFillBottom],
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: content,
      ),
    );
  }
}

/// High-contrast warm alabaster (dark mode) / twilight plum (light mode) bento card
/// matching the light/dark bento contrast from the reference design.
class HighlightBentoCard extends StatelessWidget {
  const HighlightBentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.highlightCardBg,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.28 : 0.10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Borderless pill button styled in warm peach, frosted glass, or muted plum.
class BorderlessPillButton extends StatelessWidget {
  const BorderlessPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final EdgeInsetsGeometry padding;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final bg = backgroundColor ?? p.peachAccent;
    final fg = foregroundColor ?? p.peachAccentInk;

    final inner = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );

    return Material(
      color: onPressed == null ? bg.withValues(alpha: 0.45) : bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(padding: padding, child: inner),
      ),
    );
  }
}

/// Smooth circular quota progress gauge with gradient arc and center readout.
class QuotaRingGauge extends StatelessWidget {
  const QuotaRingGauge({
    super.key,
    required this.progress,
    required this.centerPrimary,
    required this.centerSecondary,
    required this.startColor,
    required this.endColor,
    this.trackColor,
    this.primaryTextColor,
    this.secondaryTextColor,
    this.size = 114,
    this.strokeWidth = 10,
  });

  final double progress;
  final String centerPrimary;
  final String centerSecondary;
  final Color startColor;
  final Color endColor;
  final Color? trackColor;
  final Color? primaryTextColor;
  final Color? secondaryTextColor;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _QuotaRingPainter(
              progress: progress.clamp(0.0, 1.0),
              startColor: startColor,
              endColor: endColor,
              trackColor: trackColor ?? p.ringTrack,
              strokeWidth: strokeWidth,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(strokeWidth + 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerPrimary,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: primaryTextColor ?? p.inkPrimary,
                      fontFeatures: ClockyTheme.tabularFeatures,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerSecondary,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: secondaryTextColor ?? p.inkSecondary,
                      fontFeatures: ClockyTheme.tabularFeatures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuotaRingPainter extends CustomPainter {
  const _QuotaRingPainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color startColor;
  final Color endColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final sweepAngle = progress * 2 * math.pi;
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _QuotaRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor ||
        oldDelegate.trackColor != trackColor;
  }
}
