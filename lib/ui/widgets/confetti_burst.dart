import 'dart:math';
import 'package:flutter/material.dart';

class _ConfettiParticle {
  _ConfettiParticle(Random rnd)
      : x = rnd.nextDouble(),
        speedY = 0.35 + rnd.nextDouble() * 0.75,
        driftX = (rnd.nextDouble() - 0.5) * 0.28,
        size = 5.0 + rnd.nextDouble() * 5.0,
        spin = (rnd.nextDouble() - 0.5) * 8.0,
        delay = rnd.nextDouble() * 0.22,
        color = _palette[rnd.nextInt(_palette.length)];

  static const _palette = [
    Color(0xFFFF5E73),
    Color(0xFF38BDF8),
    Color(0xFFFFB800),
    Color(0xFF22C55E),
    Color(0xFFA855F7),
    Color(0xFFF472B6),
  ];

  final double x;
  final double speedY;
  final double driftX;
  final double size;
  final double spin;
  final double delay;
  final Color color;
}

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.enabled = true});

  final bool enabled;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    final rnd = Random(42);
    _particles = List.generate(48, (_) => _ConfettiParticle(rnd));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.enabled) _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          if (_ctrl.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(particles: _particles, progress: _ctrl.value),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.particles, required this.progress});

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = ((progress - p.delay) / (1.0 - p.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final opacity = (1.0 - max(0.0, (t - 0.68) / 0.32)).clamp(0.0, 1.0);
      final px = (p.x + p.driftX * t) * size.width;
      final py = (-0.06 + t * p.speedY * 1.25) * size.height;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.spin * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.progress != progress;
}
