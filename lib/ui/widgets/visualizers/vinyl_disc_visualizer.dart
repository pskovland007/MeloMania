import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class VinylDiscVisualizer extends StatefulWidget {
  const VinylDiscVisualizer({
    super.key,
    required this.isPlaying,
    required this.isMania,
    required this.fullAnimations,
    this.progress = 0.0,
  });

  final bool isPlaying;
  final bool isMania;
  final bool fullAnimations;
  final double progress;

  @override
  State<VinylDiscVisualizer> createState() => _VinylDiscVisualizerState();
}

class _VinylDiscVisualizerState extends State<VinylDiscVisualizer>
    with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _arm;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _arm = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: widget.isPlaying ? 1.0 : 0.0,
    );
    if (widget.isPlaying) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant VinylDiscVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _spin.repeat();
        _arm.forward();
      } else {
        _spin.stop();
        _arm.reverse();
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _arm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SizedBox(
      height: 118,
      width: 170,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spin, _arm]),
        builder: (_, __) => CustomPaint(
          painter: _VinylTurntablePainter(
            angle: _spin.value * 2 * pi,
            armDrop: Curves.easeOutCubic.transform(_arm.value),
            progress: widget.progress,
            primary: t.accentPrimary,
            secondary: t.accentSecondary,
            isPlaying: widget.isPlaying,
            isMania: widget.isMania,
          ),
        ),
      ),
    );
  }
}

class _VinylTurntablePainter extends CustomPainter {
  _VinylTurntablePainter({
    required this.angle,
    required this.armDrop,
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.isPlaying,
    required this.isMania,
  });

  final double angle;
  final double armDrop;
  final double progress;
  final Color primary;
  final Color secondary;
  final bool isPlaying;
  final bool isMania;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.44, size.height * 0.5);
    final radius = min(size.width * 0.36, size.height * 0.46);

    // Кольцо прогресса вокруг диска
    final ringTrack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(center, radius + 5, ringTrack);

    if (progress > 0.005) {
      final ringArc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [primary, secondary, primary],
        ).createShader(Rect.fromCircle(center: center, radius: radius + 5));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + 5),
        -pi / 2,
        2 * pi * progress.clamp(0.0, 1.0),
        false,
        ringArc,
      );
    }

    // Пластинка (вращается)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final discFill = Paint()..color = const Color(0xFF141212);
    canvas.drawCircle(Offset.zero, radius, discFill);

    // Световой блик на виниле
    final sheen = Paint()
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    canvas.drawCircle(Offset.zero, radius, sheen);

    // Дорожки
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.09);
    for (var r = radius * 0.48; r < radius * 0.94; r += 4.5) {
      canvas.drawCircle(Offset.zero, r, groove);
    }

    // Центральный пятак (яблоко пластинки)
    final labelPaint = Paint()
      ..shader = LinearGradient(
        colors: isMania ? [primary, const Color(0xFFFFD166)] : [primary, secondary],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius * 0.36));
    canvas.drawCircle(Offset.zero, radius * 0.36, labelPaint);

    // Метка вращения на пятаке
    final dotPaint = Paint()..color = Colors.black.withValues(alpha: 0.45);
    canvas.drawCircle(Offset(radius * 0.21, 0), 2.5, dotPaint);

    // Шпиндель
    canvas.drawCircle(Offset.zero, 4.5, Paint()..color = const Color(0xFF0E1117));
    canvas.restore();

    // Анимированный тонарм справа
    final pivot = Offset(center.dx + radius + 24, center.dy - radius * 0.62);
    final armAngle = 0.18 + armDrop * 0.34;
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(armAngle);

    final armPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(-6, radius * 1.15), armPaint);

    final headPaint = Paint()..color = primary;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-8, radius * 1.2), width: 7, height: 11),
        const Radius.circular(2),
      ),
      headPaint,
    );
    canvas.restore();

    // Основание тонарма
    canvas.drawCircle(pivot, 7.0, Paint()..color = const Color(0xFF2B3242));
    canvas.drawCircle(pivot, 3.0, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _VinylTurntablePainter old) => true;
}
