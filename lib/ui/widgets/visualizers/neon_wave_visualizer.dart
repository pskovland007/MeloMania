import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class NeonWaveVisualizer extends StatefulWidget {
  const NeonWaveVisualizer({
    super.key,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
  });

  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;

  @override
  State<NeonWaveVisualizer> createState() => _NeonWaveVisualizerState();
}

class _NeonWaveVisualizerState extends State<NeonWaveVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        size: const Size(double.infinity, 118),
        painter: _NeonOscilloscopePainter(
          phase: _ctrl.value * 2 * pi,
          primary: t.accentPrimary,
          secondary: t.accentSecondary,
          isPlaying: widget.isPlaying,
          isMania: widget.isMania,
          fullAnimations: widget.fullAnimations,
        ),
      ),
    );
  }
}

class _NeonOscilloscopePainter extends CustomPainter {
  _NeonOscilloscopePainter({
    required this.phase,
    required this.primary,
    required this.secondary,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
  });

  final double phase;
  final Color primary;
  final Color secondary;
  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.52;

    // Тонкая фоновая сетка осциллографа
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    for (var y = size.height * 0.2; y < size.height; y += size.height * 0.2) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final ampScale = isPlaying
        ? (isMania ? 0.42 : (fullAnimations ? 0.36 : 0.24))
        : 0.06;

    _drawWave(
      canvas,
      size,
      cy: cy,
      color: secondary,
      amp: size.height * ampScale * 0.85,
      freq: 2.6,
      phaseShift: -phase * 1.4 + 1.1,
      strokeWidth: 2.0,
      glowAlpha: isPlaying ? 0.30 : 0.10,
    );

    _drawWave(
      canvas,
      size,
      cy: cy,
      color: primary,
      amp: size.height * ampScale,
      freq: 3.4,
      phaseShift: phase * 2.0,
      strokeWidth: 2.6,
      glowAlpha: isPlaying ? 0.44 : 0.14,
    );

    // Третья тонкая гармоника при игре
    if (isPlaying && fullAnimations) {
      _drawWave(
        canvas,
        size,
        cy: cy,
        color: isMania ? const Color(0xFFFFD166) : Colors.white,
        amp: size.height * ampScale * 0.48,
        freq: 5.5,
        phaseShift: phase * 3.0 + 0.5,
        strokeWidth: 1.3,
        glowAlpha: 0.22,
      );
    }
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double cy,
    required Color color,
    required double amp,
    required double freq,
    required double phaseShift,
    required double strokeWidth,
    required double glowAlpha,
  }) {
    final path = Path();
    const steps = 90;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = t * size.width;
      final window = sin(t * pi); // плавное затухание по краям
      final y = cy +
          (sin(t * pi * 2 * freq + phaseShift) * 0.72 +
                  sin(t * pi * 2 * (freq * 1.7) - phaseShift * 0.6) * 0.28) *
              amp *
              window;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 5
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: glowAlpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(path, glow);

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: isPlaying ? 0.96 : 0.5);
    canvas.drawPath(path, core);
  }

  @override
  bool shouldRepaint(covariant _NeonOscilloscopePainter old) => true;
}
