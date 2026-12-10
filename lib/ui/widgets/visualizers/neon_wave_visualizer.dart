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
    with TickerProviderStateMixin {
  late final AnimationController _flow;
  late final AnimationController _energy;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
    _energy = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: widget.isPlaying ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant NeonWaveVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      widget.isPlaying ? _energy.forward() : _energy.reverse();
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    _energy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_flow, _energy]),
      builder: (_, __) => CustomPaint(
        size: const Size(double.infinity, 122),
        painter: _NeonSilkPainter(
          phase: _flow.value * 2 * pi,
          energy: Curves.easeInOutCubic.transform(_energy.value),
          primary: t.accentPrimary,
          secondary: t.accentSecondary,
          isMania: widget.isMania,
          fullAnimations: widget.fullAnimations,
        ),
      ),
    );
  }
}

class _NeonSilkPainter extends CustomPainter {
  _NeonSilkPainter({
    required this.phase,
    required this.energy,
    required this.primary,
    required this.secondary,
    required this.isMania,
    required this.fullAnimations,
  });

  final double phase;
  final double energy;
  final Color primary;
  final Color secondary;
  final bool isMania;
  final bool fullAnimations;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.52;
    final amp = size.height * (fullAnimations ? 0.34 : 0.24) * (0.04 + 0.96 * energy);

    _drawArc(
      canvas,
      size,
      cy: cy,
      color: secondary,
      amp: amp * 0.85,
      freq: 1.9,
      shift: -phase * 1.0 + 1.0,
      strokeWidth: 2.0,
    );
    _drawArc(
      canvas,
      size,
      cy: cy,
      color: primary,
      amp: amp * 1.05,
      freq: 2.4,
      shift: phase * 1.0,
      strokeWidth: 2.6,
    );
    if (fullAnimations) {
      _drawArc(
        canvas,
        size,
        cy: cy,
        color: isMania ? const Color(0xFFFFD166) : Colors.white,
        amp: amp * 0.48,
        freq: 3.3,
        shift: phase * 2.0 + 0.5,
        strokeWidth: 1.2,
      );
    }
  }

  void _drawArc(
    Canvas canvas,
    Size size, {
    required double cy,
    required Color color,
    required double amp,
    required double freq,
    required double shift,
    required double strokeWidth,
  }) {
    final path = Path();
    const steps = 88;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = t * size.width;
      final env = pow(sin(t * pi), 1.55).toDouble();
      final y = cy +
          (sin(t * pi * 2 * freq + shift) * 0.72 +
                  sin(t * pi * 2 * (freq * 1.45) - shift * 0.65) * 0.28) *
              amp *
              env;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 6
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.12 + 0.30 * energy)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawPath(path, glow);

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.42 + 0.56 * energy);
    canvas.drawPath(path, core);
  }

  @override
  bool shouldRepaint(covariant _NeonSilkPainter old) => true;
}
