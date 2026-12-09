import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class GlassBarsVisualizer extends StatefulWidget {
  const GlassBarsVisualizer({
    super.key,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
  });

  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;

  @override
  State<GlassBarsVisualizer> createState() => _GlassBarsVisualizerState();
}

class _GlassBarsVisualizerState extends State<GlassBarsVisualizer>
    with SingleTickerProviderStateMixin {
  static const int _barCount = 30;

  late final AnimationController _ticker;
  final List<double> _levels = List<double>.filled(_barCount, 0.12);
  final List<double> _peaks = List<double>.filled(_barCount, 0.14);
  double _phase = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addListener(_stepSimulation);
    _ticker.repeat();
  }

  void _stepSimulation() {
    final speed = widget.isPlaying
        ? (widget.isMania ? 0.17 : 0.12)
        : 0.03;
    _phase += speed;

    final beat = widget.isPlaying
        ? (0.68 + 0.32 * pow((sin(_phase * 1.65) + 1) * 0.5, 2.0))
        : 0.18;

    for (var i = 0; i < _barCount; i++) {
      final norm = (i / (_barCount - 1)) * 2.0 - 1.0; // -1..1
      final centerEnvelope = exp(-norm * norm * 1.85);
      final w1 = sin(_phase * 2.3 + i * 0.52) * 0.5 + 0.5;
      final w2 = sin(_phase * 3.9 - i * 0.85 + 1.4) * 0.5 + 0.5;
      final w3 = cos(_phase * 1.4 + i * 0.27) * 0.5 + 0.5;

      final target = widget.isPlaying
          ? (0.14 +
                  (w1 * 0.44 + w2 * 0.36 + w3 * 0.20) *
                      (0.32 + 0.68 * centerEnvelope) *
                      beat *
                      (widget.fullAnimations ? 1.0 : 0.65))
              .clamp(0.10, 0.98)
          : (0.10 + 0.08 * centerEnvelope * (sin(_phase + i * 0.4) * 0.5 + 0.5));

      final smoothing = widget.isPlaying ? 0.34 : 0.12;
      _levels[i] += (target - _levels[i]) * smoothing;

      if (_levels[i] >= _peaks[i]) {
        _peaks[i] = _levels[i];
      } else {
        _peaks[i] = max(_levels[i], _peaks[i] - (widget.isPlaying ? 0.015 : 0.025));
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return AnimatedBuilder(
      animation: _ticker,
      builder: (_, __) => CustomPaint(
        size: const Size(double.infinity, 118),
        painter: _HiFiBarsPainter(
          levels: _levels,
          peaks: _peaks,
          primary: t.accentPrimary,
          secondary: t.accentSecondary,
          isPlaying: widget.isPlaying,
          isMania: widget.isMania,
        ),
      ),
    );
  }
}

class _HiFiBarsPainter extends CustomPainter {
  _HiFiBarsPainter({
    required this.levels,
    required this.peaks,
    required this.primary,
    required this.secondary,
    required this.isPlaying,
    required this.isMania,
  });

  final List<double> levels;
  final List<double> peaks;
  final Color primary;
  final Color secondary;
  final bool isPlaying;
  final bool isMania;

  @override
  void paint(Canvas canvas, Size size) {
    final count = levels.length;
    final baselineY = size.height * 0.72;
    final maxUpH = size.height * 0.64;
    final maxDownH = size.height * 0.22;

    // Тонкая базовая ось свечения
    final axisPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          primary.withValues(alpha: isPlaying ? 0.45 : 0.18),
          secondary.withValues(alpha: isPlaying ? 0.45 : 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, baselineY, size.width, 1))
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, baselineY), Offset(size.width, baselineY), axisPaint);

    final slotW = size.width / count;
    final barW = (slotW * 0.56).clamp(3.0, 7.5);
    final radius = Radius.circular(barW * 0.5);

    for (var i = 0; i < count; i++) {
      final frac = i / (count - 1);
      final cx = slotW * (i + 0.5);
      final upH = (levels[i] * maxUpH).clamp(4.0, maxUpH);
      final peakY = baselineY - (peaks[i] * maxUpH).clamp(5.0, maxUpH);
      final colorAtX = Color.lerp(primary, secondary, frac)!;
      final topColor = isMania
          ? Color.lerp(colorAtX, const Color(0xFFFFD166), 0.35)!
          : Color.lerp(colorAtX, Colors.white, 0.22)!;

      // Основной столбик вверх
      final upRect = Rect.fromLTWH(cx - barW * 0.5, baselineY - upH, barW, upH);
      final barPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            colorAtX.withValues(alpha: isPlaying ? 0.85 : 0.42),
            topColor.withValues(alpha: isPlaying ? 1.0 : 0.55),
          ],
        ).createShader(upRect);

      if (isPlaying && levels[i] > 0.55) {
        final glowPaint = Paint()
          ..color = colorAtX.withValues(alpha: isMania ? 0.28 : 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
        canvas.drawRRect(RRect.fromRectAndRadius(upRect, radius), glowPaint);
      }

      canvas.drawRRect(RRect.fromRectAndRadius(upRect, radius), barPaint);

      // Падающая пиковая точка (peak-hold cap)
      if (isPlaying) {
        final capRect = Rect.fromLTWH(cx - barW * 0.5, peakY - 3.5, barW, 2.5);
        final capPaint = Paint()..color = Colors.white.withValues(alpha: 0.88);
        canvas.drawRRect(RRect.fromRectAndRadius(capRect, const Radius.circular(1.5)), capPaint);
      }

      // Зеркальное отражение вниз
      final downH = (levels[i] * maxDownH).clamp(2.0, maxDownH);
      final downRect = Rect.fromLTWH(cx - barW * 0.5, baselineY + 2, barW, downH);
      final reflPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colorAtX.withValues(alpha: isPlaying ? 0.32 : 0.14),
            colorAtX.withValues(alpha: 0.0),
          ],
        ).createShader(downRect);
      canvas.drawRRect(RRect.fromRectAndRadius(downRect, radius), reflPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HiFiBarsPainter oldDelegate) => true;
}
