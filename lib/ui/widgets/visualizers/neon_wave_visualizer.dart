import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class NeonWaveVisualizer extends StatefulWidget {
  const NeonWaveVisualizer({
    super.key,
    required this.isPlaying,
    required this.progress,
    required this.isMania,
    required this.fullAnimations,
    required this.statusLabel,
  });

  final bool isPlaying;
  final double progress;
  final bool isMania;
  final bool fullAnimations;
  final String statusLabel;

  @override
  State<NeonWaveVisualizer> createState() => _NeonWaveVisualizerState();
}

class _NeonWaveVisualizerState extends State<NeonWaveVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SizedBox(
      height: 152,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _NeonWavePainter(
              phase: _controller.value * 2 * pi,
              progress: widget.progress,
              isPlaying: widget.isPlaying,
              isMania: widget.isMania,
              fullAnimations: widget.fullAnimations,
              primary: t.accentPrimary,
              secondary: t.accentSecondary,
              trackBg: t.cardBorder,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.isPlaying ? Icons.graphic_eq_rounded : Icons.hearing_rounded,
                    color: widget.isMania ? t.accentSecondary : t.accentPrimary,
                    size: 28,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.statusLabel,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NeonWavePainter extends CustomPainter {
  _NeonWavePainter({
    required this.phase,
    required this.progress,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
    required this.primary,
    required this.secondary,
    required this.trackBg,
  });

  final double phase;
  final double progress;
  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;
  final Color primary;
  final Color secondary;
  final Color trackBg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * 0.37;

    // Неоновая расходящаяся волна по горизонтали
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isMania ? 2.8 : 2.0
      ..color = secondary.withValues(alpha: isPlaying ? 0.78 : 0.25);

    if (fullAnimations) {
      wavePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, isMania ? 6 : 3);
    }

    final path = Path();
    final amp = isPlaying ? (isMania ? 24.0 : 15.0) : 3.0;
    for (var x = 0.0; x <= size.width; x += 6) {
      final norm = (x - center.dx) / (size.width / 2);
      final envelope = exp(-norm * norm * 2.2);
      final y = center.dy + sin(x * 0.055 + phase * (isMania ? 2 : 1)) * amp * envelope;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, wavePaint);

    // Фоновое кольцо кругового таймера
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = trackBg.withValues(alpha: 0.4),
    );

    // Активная дуга таймера
    final sweepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: [primary, secondary, primary])
          .createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress.clamp(0.0, 1.0),
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _NeonWavePainter old) =>
      old.phase != phase || old.progress != progress || old.isPlaying != isPlaying || old.isMania != isMania;
}
