import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Organic, slightly abstract atmospheric landscape whose sun and moon travel
/// across the sky in real time based on [now], with expressive time-of-day
/// palettes:
/// - Morning: warm golden-yellow sunrise glow
/// - Midday: vivid bright blue sky & crisp sunlit ridges
/// - Evening: fiery orange-red sunset sky & backlit silhouettes
/// - Night (sunset to sunrise): calm twilight plum-indigo sky with soft stars & moon
class HorizonArtBackground extends StatelessWidget {
  const HorizonArtBackground({
    super.key,
    required this.isDark,
    required this.isClockedIn,
    required this.now,
    this.child,
  });

  final bool isDark;
  final bool isClockedIn;
  final DateTime now;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HorizonArtPainter(
                isDark: isDark,
                isClockedIn: isClockedIn,
                now: now,
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _SkyPalette {
  const _SkyPalette({
    required this.skyTop,
    required this.skyUpperMid,
    required this.skyLowerMid,
    required this.skyHorizon,
    required this.glow,
    required this.cloud,
    required this.farTop,
    required this.farBottom,
    required this.midTop,
    required this.midBottom,
    required this.nearTop,
    required this.nearBottom,
    required this.lakeMid,
    required this.lakeBottom,
    required this.pine,
    required this.ripple,
  });

  final Color skyTop;
  final Color skyUpperMid;
  final Color skyLowerMid;
  final Color skyHorizon;
  final Color glow;
  final Color cloud;
  final Color farTop;
  final Color farBottom;
  final Color midTop;
  final Color midBottom;
  final Color nearTop;
  final Color nearBottom;
  final Color lakeMid;
  final Color lakeBottom;
  final Color pine;
  final Color ripple;

  // 1. Morning — vivid warm golden-yellow sunrise tint
  static const morning = _SkyPalette(
    skyTop: Color(0xFF5D8FC2),
    skyUpperMid: Color(0xFFDBBE6E),
    skyLowerMid: Color(0xFFF6D97A),
    skyHorizon: Color(0xFFFFF1B0),
    glow: Color(0xFFFFF4B8),
    cloud: Color(0xFFFFF6CF),
    farTop: Color(0xFFBFA872),
    farBottom: Color(0xFF917C54),
    midTop: Color(0xFF8C7752),
    midBottom: Color(0xFF5D4F39),
    nearTop: Color(0xFF5A4B37),
    nearBottom: Color(0xFF332A20),
    lakeMid: Color(0xFF6B5B40),
    lakeBottom: Color(0xFF3D3326),
    pine: Color(0xFF262018),
    ripple: Color(0xFFFFF0A8),
  );

  // 2. Daytime — bright vivid azure blue sky
  static const day = _SkyPalette(
    skyTop: Color(0xFF196CD4),
    skyUpperMid: Color(0xFF3F98F0),
    skyLowerMid: Color(0xFF7BC4FB),
    skyHorizon: Color(0xFFC4E7FF),
    glow: Color(0xFFFFFBE6),
    cloud: Color(0xFFFFFFFF),
    farTop: Color(0xFF6A97C9),
    farBottom: Color(0xFF4B74A6),
    midTop: Color(0xFF476D9A),
    midBottom: Color(0xFF2D4B73),
    nearTop: Color(0xFF2D4B6C),
    nearBottom: Color(0xFF19304A),
    lakeMid: Color(0xFF2B5685),
    lakeBottom: Color(0xFF1A3657),
    pine: Color(0xFF13263B),
    ripple: Color(0xFFE3F5FF),
  );

  // 3. Evening — exaggerated fiery orange-red sunset
  static const evening = _SkyPalette(
    skyTop: Color(0xFF582246),
    skyUpperMid: Color(0xFFC13A32),
    skyLowerMid: Color(0xFFEC5B2D),
    skyHorizon: Color(0xFFFF9340),
    glow: Color(0xFFFFB25E),
    cloud: Color(0xFFFFB88A),
    farTop: Color(0xFFAB4A47),
    farBottom: Color(0xFF7A313D),
    midTop: Color(0xFF782F3D),
    midBottom: Color(0xFF4A1D31),
    nearTop: Color(0xFF4C1F30),
    nearBottom: Color(0xFF281120),
    lakeMid: Color(0xFF6E2C36),
    lakeBottom: Color(0xFF381623),
    pine: Color(0xFF210E19),
    ripple: Color(0xFFFFA552),
  );

  // 4. Night (sunset to sunrise) — calm twilight plum-indigo palette
  static const night = _SkyPalette(
    skyTop: Color(0xFF221D3B),
    skyUpperMid: Color(0xFF3B325E),
    skyLowerMid: Color(0xFF5E4E82),
    skyHorizon: Color(0xFF8D6D91),
    glow: Color(0xFFD6C2E8),
    cloud: Color(0xFF9C88B5),
    farTop: Color(0xFF574A7A),
    farBottom: Color(0xFF393057),
    midTop: Color(0xFF3D345C),
    midBottom: Color(0xFF26203E),
    nearTop: Color(0xFF2B2444),
    nearBottom: Color(0xFF1B172F),
    lakeMid: Color(0xFF2A2342),
    lakeBottom: Color(0xFF1A162E),
    pine: Color(0xFF161226),
    ripple: Color(0xFFD8CDF0),
  );

  static _SkyPalette blend(List<(_SkyPalette, double)> weighted) {
    Color mix(Color Function(_SkyPalette) pick) {
      var total = 0.0;
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      for (final (pal, w) in weighted) {
        if (w <= 0.0) continue;
        final c = pick(pal);
        r += c.r * w;
        g += c.g * w;
        b += c.b * w;
        total += w;
      }
      if (total <= 0.0001) return pick(day);
      return Color.fromARGB(
        255,
        ((r / total) * 255).round().clamp(0, 255),
        ((g / total) * 255).round().clamp(0, 255),
        ((b / total) * 255).round().clamp(0, 255),
      );
    }

    return _SkyPalette(
      skyTop: mix((p) => p.skyTop),
      skyUpperMid: mix((p) => p.skyUpperMid),
      skyLowerMid: mix((p) => p.skyLowerMid),
      skyHorizon: mix((p) => p.skyHorizon),
      glow: mix((p) => p.glow),
      cloud: mix((p) => p.cloud),
      farTop: mix((p) => p.farTop),
      farBottom: mix((p) => p.farBottom),
      midTop: mix((p) => p.midTop),
      midBottom: mix((p) => p.midBottom),
      nearTop: mix((p) => p.nearTop),
      nearBottom: mix((p) => p.nearBottom),
      lakeMid: mix((p) => p.lakeMid),
      lakeBottom: mix((p) => p.lakeBottom),
      pine: mix((p) => p.pine),
      ripple: mix((p) => p.ripple),
    );
  }
}

class _HorizonArtPainter extends CustomPainter {
  const _HorizonArtPainter({
    required this.isDark,
    required this.isClockedIn,
    required this.now,
  });

  final bool isDark;
  final bool isClockedIn;
  final DateTime now;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // --- 1. Real-world solar & lunar sky geometry ---
    final hour = now.hour + now.minute / 60.0 + now.second / 3600.0;
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    // Seasonal daylight length (~9.4h late Dec, ~15h late Jun)
    final season = math.cos(2 * math.pi * (dayOfYear - 172) / 365.0);
    final halfDaylight = 6.1 + 1.45 * season;
    const solarNoon = 12.25;
    final sunrise = solarNoon - halfDaylight;
    final sunset = solarNoon + halfDaylight;
    final dayLength = sunset - sunrise;

    final sunT = (hour - sunrise) / dayLength; // 0 = sunrise, 0.5 = noon, 1 = sunset
    final sunVisible = sunT >= -0.06 && sunT <= 1.06;
    final sunElevation = sunVisible
        ? math.sin(sunT.clamp(0.0, 1.0) * math.pi)
        : 0.0;

    final nightDuration = 24.0 - dayLength;
    final hoursSinceSunset =
        hour >= sunset ? (hour - sunset) : (hour + 24.0 - sunset);
    final moonT = hoursSinceSunset / nightDuration; // 0 = dusk, 0.5 = midnight, 1 = dawn
    final moonVisible = !sunVisible || sunT < 0.04 || sunT > 0.96;
    final moonElevation = moonVisible
        ? math.sin(moonT.clamp(0.0, 1.0) * math.pi)
        : 0.0;

    // --- 2. 4-phase time-of-day weights ---
    // Morning golden-yellow peaks right after sunrise (sunT ~ 0.08)
    final morningW = _bell(sunT, 0.08, 0.14);
    // Evening fiery orange-red peaks just before sunset (sunT ~ 0.92)
    final eveningW = _bell(sunT, 0.92, 0.14);
    // Bright vivid daytime blue dominates from mid-morning through mid-afternoon
    final dayW = sunVisible
        ? (_smoothstep(0.10, 0.30, sunT) * (1.0 - _smoothstep(0.70, 0.90, sunT))) *
            1.45
        : 0.0;

    // Calm twilight plum-indigo spans all night from sunset to sunrise
    final nightW = !sunVisible ? 1.5 : 0.0;

    final pal = _SkyPalette.blend([
      (_SkyPalette.morning, morningW),
      (_SkyPalette.day, dayW),
      (_SkyPalette.evening, eveningW),
      (_SkyPalette.night, nightW),
    ]);

    final totalW = morningW + dayW + eveningW + nightW;
    final normNight = totalW > 0 ? nightW / totalW : 0.0;
    final normMorning = totalW > 0 ? morningW / totalW : 0.0;
    final normEvening = totalW > 0 ? eveningW / totalW : 0.0;

    // Celestial coordinates
    final sunCenter = Offset(
      size.width * (0.08 + 0.84 * sunT.clamp(-0.06, 1.06)),
      size.height * (0.58 - 0.43 * sunElevation),
    );
    final moonCenter = Offset(
      size.width * (0.10 + 0.80 * moonT.clamp(-0.05, 1.05)),
      size.height * (0.55 - 0.38 * moonElevation),
    );
    final lightSource = sunVisible && sunElevation >= 0.04
        ? sunCenter
        : moonCenter;

    // --- 3. Sky Gradient & Atmospheric Halo ---
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            pal.skyTop,
            pal.skyUpperMid,
            pal.skyLowerMid,
            pal.skyHorizon,
          ],
          stops: const [0.0, 0.30, 0.56, 0.78],
        ).createShader(rect),
    );

    // Directional solar/lunar atmospheric wash
    canvas.drawCircle(
      lightSource,
      size.width * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.glow.withValues(alpha: isClockedIn ? 0.42 : 0.32),
            pal.glow.withValues(alpha: 0.12),
            Colors.transparent,
          ],
          stops: const [0.0, 0.44, 1.0],
        ).createShader(
          Rect.fromCircle(center: lightSource, radius: size.width * 0.45),
        ),
    );

    // --- 4. Soft twilight starfield across night ---
    final starStrength = (normNight * 0.85 + normEvening * 0.18).clamp(0.0, 0.9);
    if (starStrength > 0.05) {
      _paintStarfield(canvas, size, starStrength);
    }

    // --- 5. Real-position Sun and/or Moon ---
    if (sunVisible) {
      final sunOpacity = (sunT < 0.0
              ? (1.0 + sunT / 0.06)
              : sunT > 1.0
                  ? (1.0 - (sunT - 1.0) / 0.06)
                  : 1.0)
          .clamp(0.0, 1.0);
      _paintSun(canvas, sunCenter, sunOpacity, normMorning, normEvening);
    }

    if (moonVisible && (!sunVisible || normNight > 0.25)) {
      final moonOpacity = (normNight * 1.15).clamp(0.35, 0.96);
      _paintMoon(canvas, moonCenter, moonOpacity, pal.skyUpperMid);
    }

    // --- 6. Organic Soft Clouds ---
    final cloudAlpha = (0.34 - normNight * 0.14).clamp(0.16, 0.36);
    _paintSoftCloud(
      canvas,
      Offset(size.width * 0.22, size.height * 0.24),
      size.width * 0.27,
      18,
      lightSource,
      pal.cloud,
      cloudAlpha,
    );
    _paintSoftCloud(
      canvas,
      Offset(size.width * 0.74, size.height * 0.30),
      size.width * 0.28,
      16,
      lightSource,
      pal.cloud,
      cloudAlpha * 0.92,
    );
    _paintSoftCloud(
      canvas,
      Offset(size.width * 0.49, size.height * 0.16),
      size.width * 0.19,
      11,
      lightSource,
      pal.cloud,
      cloudAlpha * 0.80,
    );

    // --- 7. Organic Layered Bezier Mountain Ranges ---
    _paintOrganicRange(
      canvas,
      size,
      controlPoints: [
        Offset(0, size.height * 0.62),
        Offset(size.width * 0.12, size.height * 0.48),
        Offset(size.width * 0.24, size.height * 0.54),
        Offset(size.width * 0.39, size.height * 0.40),
        Offset(size.width * 0.52, size.height * 0.49),
        Offset(size.width * 0.67, size.height * 0.38),
        Offset(size.width * 0.83, size.height * 0.50),
        Offset(size.width * 0.94, size.height * 0.44),
        Offset(size.width, size.height * 0.50),
      ],
      topColor: pal.farTop.withValues(alpha: 0.84),
      bottomColor: pal.farBottom,
      rimHighlightColor: pal.glow.withValues(alpha: 0.28),
      lightX: lightSource.dx,
    );

    // Valley mist band
    _paintMistBand(
      canvas,
      size,
      yCenter: size.height * 0.61,
      height: size.height * 0.16,
      color: pal.skyHorizon.withValues(alpha: normNight > 0.5 ? 0.20 : 0.28),
    );

    _paintOrganicRange(
      canvas,
      size,
      controlPoints: [
        Offset(0, size.height * 0.65),
        Offset(size.width * 0.15, size.height * 0.53),
        Offset(size.width * 0.31, size.height * 0.62),
        Offset(size.width * 0.47, size.height * 0.49),
        Offset(size.width * 0.62, size.height * 0.61),
        Offset(size.width * 0.78, size.height * 0.48),
        Offset(size.width * 0.92, size.height * 0.58),
        Offset(size.width, size.height * 0.55),
      ],
      topColor: pal.midTop,
      bottomColor: pal.midBottom,
      rimHighlightColor: pal.glow.withValues(alpha: 0.20),
      lightX: lightSource.dx,
    );

    _paintOrganicRange(
      canvas,
      size,
      controlPoints: [
        Offset(0, size.height * 0.68),
        Offset(size.width * 0.18, size.height * 0.62),
        Offset(size.width * 0.36, size.height * 0.73),
        Offset(size.width * 0.52, size.height * 0.75),
        Offset(size.width * 0.70, size.height * 0.72),
        Offset(size.width * 0.87, size.height * 0.61),
        Offset(size.width, size.height * 0.66),
      ],
      topColor: pal.nearTop,
      bottomColor: pal.nearBottom,
      rimHighlightColor: pal.glow.withValues(alpha: 0.14),
      lightX: lightSource.dx,
    );

    // --- 8. Alpine Lake & Live Sun/Moon Reflection ---
    final lakeTop = size.height * 0.74;
    final lakeRect = Rect.fromLTWH(0, lakeTop, size.width, size.height - lakeTop);
    canvas.drawRect(
      lakeRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(pal.skyLowerMid, pal.lakeMid, 0.58)!,
            pal.lakeMid,
            pal.lakeBottom,
          ],
        ).createShader(lakeRect),
    );

    final reflectX = lightSource.dx.clamp(size.width * 0.12, size.width * 0.88);
    for (var i = 0; i < 6; i++) {
      final t = i / 5.0;
      final ry = lakeTop + 7 + i * 7.5;
      final rw = (38.0 - t * 18.0) + (i.isEven ? 10 : -4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(reflectX, ry), width: rw, height: 2.2),
          const Radius.circular(999),
        ),
        Paint()
          ..color = pal.ripple
              .withValues(alpha: (0.48 - t * 0.26).clamp(0.10, 0.55)),
      );
    }

    // --- 9. Organic Foreground Evergreen Banks ---
    _paintOrganicEvergreenBank(canvas, size, isLeft: true, color: pal.pine);
    _paintOrganicEvergreenBank(canvas, size, isLeft: false, color: pal.pine);

    // --- 10. Subtle bottom legibility scrim so white text & controls pop cleanly ---
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.08),
            Colors.black.withValues(alpha: 0.16),
            pal.pine.withValues(alpha: 0.64),
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(rect),
    );
  }

  void _paintStarfield(
    Canvas canvas,
    Size size,
    double strength,
  ) {
    final rng = math.Random(108);
    for (var i = 0; i < 28; i++) {
      final sx = rng.nextDouble() * size.width;
      final sy = rng.nextDouble() * size.height * 0.52;
      final r = 0.7 + rng.nextDouble() * 1.1;
      final twinkle = 0.45 + rng.nextDouble() * 0.55;
      canvas.drawCircle(
        Offset(sx, sy),
        r,
        Paint()
          ..color = const Color(0xFFFFFBF4)
              .withValues(alpha: (strength * twinkle).clamp(0.0, 1.0)),
      );
    }
  }

  void _paintSun(
    Canvas canvas,
    Offset center,
    double opacity,
    double morningW,
    double eveningW,
  ) {
    final haloInner = eveningW > morningW && eveningW > 0.25
        ? const Color(0xFFFFB25E)
        : morningW > 0.25
            ? const Color(0xFFFFF099)
            : const Color(0xFFFFFDF0);
    final discEdge = eveningW > morningW && eveningW > 0.25
        ? const Color(0xFFFF6D3B)
        : morningW > 0.25
            ? const Color(0xFFFFDE73)
            : const Color(0xFFFFF3CC);

    canvas.drawCircle(
      center,
      48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloInner.withValues(alpha: 0.52 * opacity),
            discEdge.withValues(alpha: 0.18 * opacity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 48)),
    );

    final discRadius = 15.5 + (morningW + eveningW).clamp(0.0, 1.0) * 3.0;
    canvas.drawCircle(
      center,
      discRadius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.2),
          colors: [
            const Color(0xFFFFFEF8).withValues(alpha: 0.98 * opacity),
            discEdge.withValues(alpha: 0.95 * opacity),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: discRadius)),
    );
  }

  void _paintMoon(
    Canvas canvas,
    Offset center,
    double opacity,
    Color skyTint,
  ) {
    final refNewMoon = DateTime.utc(2024, 1, 11, 11, 57);
    final days = now.toUtc().difference(refNewMoon).inHours / 24.0;
    const synodicMonth = 29.53059;
    final phase =
        ((days % synodicMonth) + synodicMonth) % synodicMonth / synodicMonth;

    const r = 14.0;

    canvas.drawCircle(
      center,
      38,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFEEF0FF).withValues(alpha: 0.42 * opacity),
            const Color(0xFFB3BCEF).withValues(alpha: 0.12 * opacity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 38)),
    );

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()..color = const Color(0xFFF8F9FF).withValues(alpha: opacity),
    );

    final shadowShift = (phase - 0.5) * 2.0;
    if (shadowShift.abs() > 0.12) {
      final offsetDx = shadowShift > 0
          ? -(1.0 - shadowShift) * r * 1.55 - r * 0.35
          : (1.0 + shadowShift) * r * 1.55 + r * 0.35;
      canvas.drawCircle(
        center.translate(offsetDx.clamp(-r * 1.35, r * 1.35), -1.5),
        r * 1.02,
        Paint()..color = skyTint.withValues(alpha: 0.88 * opacity),
      );
    }
    canvas.restore();
  }

  void _paintSoftCloud(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    Offset lightSource,
    Color cloudColor,
    double alpha,
  ) {
    final path = Path()
      ..moveTo(center.dx - width * 0.5, center.dy + height * 0.35)
      ..cubicTo(
        center.dx - width * 0.45,
        center.dy - height * 0.35,
        center.dx - width * 0.18,
        center.dy - height * 0.72,
        center.dx - width * 0.02,
        center.dy - height * 0.45,
      )
      ..cubicTo(
        center.dx + width * 0.12,
        center.dy - height * 0.92,
        center.dx + width * 0.38,
        center.dy - height * 0.52,
        center.dx + width * 0.5,
        center.dy + height * 0.32,
      )
      ..cubicTo(
        center.dx + width * 0.25,
        center.dy + height * 0.55,
        center.dx - width * 0.25,
        center.dy + height * 0.55,
        center.dx - width * 0.5,
        center.dy + height * 0.35,
      )
      ..close();

    final lightOnLeft = lightSource.dx < center.dx;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: lightOnLeft ? Alignment.topLeft : Alignment.topRight,
          end: lightOnLeft ? Alignment.bottomRight : Alignment.bottomLeft,
          colors: [
            cloudColor.withValues(alpha: (alpha * 1.25).clamp(0.0, 0.55)),
            cloudColor.withValues(alpha: (alpha * 0.38).clamp(0.0, 0.35)),
          ],
        ).createShader(
          Rect.fromCenter(center: center, width: width, height: height * 2),
        ),
    );
  }

  void _paintOrganicRange(
    Canvas canvas,
    Size size, {
    required List<Offset> controlPoints,
    required Color topColor,
    required Color bottomColor,
    required Color rimHighlightColor,
    required double lightX,
  }) {
    final path = Path()..moveTo(controlPoints.first.dx, controlPoints.first.dy);
    for (var i = 0; i < controlPoints.length - 1; i++) {
      final p0 = controlPoints[i];
      final p1 = controlPoints[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      if (i == 0) {
        path.lineTo(mid.dx, mid.dy);
      } else {
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
    }
    path
      ..lineTo(controlPoints.last.dx, controlPoints.last.dy)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
          stops: const [0.35, 0.92],
        ).createShader(rect),
    );

    final ridgeLine = Path()
      ..moveTo(controlPoints.first.dx, controlPoints.first.dy);
    for (var i = 0; i < controlPoints.length - 1; i++) {
      final p0 = controlPoints[i];
      final p1 = controlPoints[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      if (i == 0) {
        ridgeLine.lineTo(mid.dx, mid.dy);
      } else {
        ridgeLine.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
    }
    ridgeLine.lineTo(controlPoints.last.dx, controlPoints.last.dy);

    final alignX = ((lightX / size.width) * 2 - 1).clamp(-1.0, 1.0);
    canvas.drawPath(
      ridgeLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..shader = LinearGradient(
          begin: Alignment(alignX, -1),
          end: Alignment(-alignX, 1),
          colors: [rimHighlightColor, Colors.transparent],
        ).createShader(rect),
    );
  }

  void _paintMistBand(
    Canvas canvas,
    Size size, {
    required double yCenter,
    required double height,
    required Color color,
  }) {
    final bandRect = Rect.fromCenter(
      center: Offset(size.width / 2, yCenter),
      width: size.width,
      height: height,
    );
    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, color, Colors.transparent],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bandRect),
    );
  }

  void _paintOrganicEvergreenBank(
    Canvas canvas,
    Size size, {
    required bool isLeft,
    required Color color,
  }) {
    final paint = Paint()..color = color;
    final bankPath = Path();

    if (isLeft) {
      bankPath
        ..moveTo(0, size.height)
        ..lineTo(0, size.height * 0.72)
        ..cubicTo(
          size.width * 0.12,
          size.height * 0.74,
          size.width * 0.25,
          size.height * 0.80,
          size.width * 0.36,
          size.height * 0.88,
        )
        ..lineTo(size.width * 0.42, size.height)
        ..close();
    } else {
      bankPath
        ..moveTo(size.width, size.height)
        ..lineTo(size.width, size.height * 0.70)
        ..cubicTo(
          size.width * 0.87,
          size.height * 0.73,
          size.width * 0.75,
          size.height * 0.80,
          size.width * 0.64,
          size.height * 0.88,
        )
        ..lineTo(size.width * 0.58, size.height)
        ..close();
    }
    canvas.drawPath(bankPath, paint);

    final trees = isLeft
        ? const [
            (0.03, 0.73, 28.0, 12.0),
            (0.09, 0.75, 34.0, 14.0),
            (0.15, 0.77, 24.0, 11.0),
            (0.21, 0.80, 29.0, 12.0),
            (0.27, 0.83, 19.0, 9.0),
          ]
        : const [
            (0.97, 0.71, 32.0, 13.0),
            (0.91, 0.74, 36.0, 14.0),
            (0.84, 0.76, 26.0, 11.0),
            (0.78, 0.79, 28.0, 12.0),
            (0.72, 0.83, 20.0, 9.0),
          ];

    for (final (xf, yf, h, w) in trees) {
      final bx = size.width * xf;
      final by = size.height * yf;
      final tree = Path()
        ..moveTo(bx, by - h)
        ..quadraticBezierTo(bx + w * 0.35, by - h * 0.62, bx + w * 0.55, by - h * 0.52)
        ..quadraticBezierTo(bx + w * 0.32, by - h * 0.48, bx + w * 0.78, by - h * 0.26)
        ..quadraticBezierTo(bx + w * 0.45, by - h * 0.22, bx + w, by + 6)
        ..lineTo(bx - w, by + 6)
        ..quadraticBezierTo(bx - w * 0.45, by - h * 0.22, bx - w * 0.78, by - h * 0.26)
        ..quadraticBezierTo(bx - w * 0.32, by - h * 0.48, bx - w * 0.55, by - h * 0.52)
        ..quadraticBezierTo(bx - w * 0.35, by - h * 0.62, bx, by - h)
        ..close();
      canvas.drawPath(tree, paint);
    }
  }

  double _bell(double x, double center, double width) {
    final d = (x - center) / width;
    return math.exp(-d * d);
  }

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  bool shouldRepaint(covariant _HorizonArtPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.isClockedIn != isClockedIn ||
        oldDelegate.now.minute != now.minute ||
        oldDelegate.now.hour != now.hour;
  }
}
