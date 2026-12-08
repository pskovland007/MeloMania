import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class VinylDiscVisualizer extends StatefulWidget {
  const VinylDiscVisualizer({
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
  State<VinylDiscVisualizer> createState() => _VinylDiscVisualizerState();
}

class _VinylDiscVisualizerState extends State<VinylDiscVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 146,
          height: 146,
          child: AnimatedBuilder(
            animation: _spin,
            builder: (context, _) {
              final angle = widget.isPlaying
                  ? _spin.value * 2 * pi * (widget.isMania ? 1.5 : 1.0)
                  : 0.0;
              return CustomPaint(
                painter: _VinylRingPainter(
                  angle: angle,
                  progress: widget.progress,
                  isPlaying: widget.isPlaying,
                  isMania: widget.isMania,
                  fullAnimations: widget.fullAnimations,
                  primary: t.accentPrimary,
                  secondary: t.accentSecondary,
                  surface: t.bgPrimary,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.statusLabel,
          style: TextStyle(color: t.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _VinylRingPainter extends CustomPainter {
  _VinylRingPainter({
    required this.angle,
    required this.progress,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
    required this.primary,
    required this.secondary,
    required this.surface,
  });

  final double angle;
  final double progress;
  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;
  final Color primary;
  final Color secondary;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final discR = size.width * 0.35;

    // Кольцевой эквалайзер вокруг пластинки
    final bars = fullAnimations ? 32 : 16;
    final barPaint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < bars; i++) {
      final theta = (2 * pi * i / bars) - pi / 2;
      final pulse = isPlaying
          ? (0.35 + 0.65 * (0.5 + 0.5 * sin(angle * 4 + i * 0.7))) * (isMania ? 1.3 : 1.0)
          : 0.18;
      final barLen = 5 + 13 * pulse;
      final p1 = center + Offset(cos(theta), sin(theta)) * (discR + 5);
      final p2 = center + Offset(cos(theta), sin(theta)) * (discR + 5 + barLen);
      final filled = (i / bars) <= progress;
      barPaint.color = filled ? primary : secondary.withValues(alpha: 0.35);
      canvas.drawLine(p1, p2, barPaint);
    }

    // Сама виниловая пластинка
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    canvas.drawCircle(Offset.zero, discR, Paint()..color = const Color(0xFF171514));
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.08);
    for (final ratio in [0.88, 0.74, 0.60]) {
      canvas.drawCircle(Offset.zero, discR * ratio, groovePaint);
    }

    // Блик вращения
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: discR * 0.8),
      -0.4,
      0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = primary.withValues(alpha: 0.25),
    );

    // Центральный янтарно-медный лейбл
    canvas.drawCircle(
      Offset.zero,
      discR * 0.36,
      Paint()
        ..shader = LinearGradient(colors: [primary, secondary])
            .createShader(Rect.fromCircle(center: Offset.zero, radius: discR * 0.36)),
    );
    canvas.drawCircle(Offset.zero, 5, Paint()..color = surface);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VinylRingPainter old) =>
      old.angle != angle || old.progress != progress || old.isPlaying != isPlaying || old.isMania != isMania;
}
