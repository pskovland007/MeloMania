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
    with TickerProviderStateMixin {
  late final AnimationController _flow;
  late final AnimationController _energy;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
    _energy = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.isPlaying ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant GlassBarsVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _energy.forward();
      } else {
        _energy.reverse();
      }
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
        painter: _LiquidAuroraPainter(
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

class _LiquidAuroraPainter extends CustomPainter {
  _LiquidAuroraPainter({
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
    final cy = size.height * 0.54;
    final breath = 0.84 + 0.16 * sin(phase * 2.0);
    final baseAmp = size.height * (fullAnimations ? 0.34 : 0.24) * (0.04 + 0.96 * energy) * breath;

    // Тонкая горизонтальная световая ось (остаётся спокойной на паузе)
    final horizonPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          primary.withValues(alpha: 0.22 + 0.24 * energy),
          secondary.withValues(alpha: 0.22 + 0.24 * energy),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, cy - 1, size.width, 2))
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), horizonPaint);

    // Слой 1: мягкая задняя шёлковая лента (accentSecondary)
    _drawSilkRibbon(
      canvas,
      size,
      cy: cy,
      amp: baseAmp * 0.92,
      freq: 1.55,
      shift: -phase * 1.0 + 0.9,
      c1: secondary,
      c2: primary,
      fillAlpha: 0.10 + 0.12 * energy,
      strokeAlpha: 0.32 + 0.42 * energy,
      strokeWidth: 1.8,
    );

    // Слой 2: основная центральная волна (accentPrimary -> accentSecondary)
    _drawSilkRibbon(
      canvas,
      size,
      cy: cy,
      amp: baseAmp * 1.08,
      freq: 2.05,
      shift: phase * 1.0,
      c1: primary,
      c2: secondary,
      fillAlpha: 0.12 + 0.18 * energy,
      strokeAlpha: 0.48 + 0.50 * energy,
      strokeWidth: 2.5,
      glow: true,
    );

    // Слой 3: тонкий воздушный блик (белый / золотой в МАНИИ)
    if (fullAnimations) {
      final highlightColor = isMania ? const Color(0xFFFFD166) : Colors.white;
      _drawSilkRibbon(
        canvas,
        size,
        cy: cy,
        amp: baseAmp * 0.58,
        freq: 2.85,
        shift: phase * 2.0 + 1.8,
        c1: highlightColor,
        c2: primary,
        fillAlpha: 0.04 + 0.07 * energy,
        strokeAlpha: 0.24 + 0.52 * energy,
        strokeWidth: 1.4,
      );
    }
  }

  void _drawSilkRibbon(
    Canvas canvas,
    Size size, {
    required double cy,
    required double amp,
    required double freq,
    required double shift,
    required Color c1,
    required Color c2,
    required double fillAlpha,
    required double strokeAlpha,
    required double strokeWidth,
    bool glow = false,
  }) {
    const steps = 84;
    final topPath = Path();
    final ribbonPath = Path();
    final upperPts = <Offset>[];
    final lowerPts = <Offset>[];

    for (var i = 0; i <= steps; i++) {
      final u = i / steps;
      final x = u * size.width;
      // Колоколообразное плавное сведение волны к нулю на краях
      final envelope = pow(sin(u * pi), 1.6).toDouble();
      final wave = sin(u * pi * 2.0 * freq + shift) * 0.72 +
          sin(u * pi * 2.0 * (freq * 0.62) - shift * 0.8) * 0.28;
      final dy = wave * amp * envelope;
      final thickness = (3.0 + amp * 0.42 * (0.45 + 0.55 * (sin(u * pi * 3.0 + shift) * 0.5 + 0.5))) *
          envelope;

      final pTop = Offset(x, cy + dy - thickness * 0.5);
      final pBot = Offset(x, cy + dy + thickness * 0.5);
      upperPts.add(pTop);
      lowerPts.add(pBot);
      if (i == 0) {
        topPath.moveTo(pTop.dx, pTop.dy);
      } else {
        topPath.lineTo(pTop.dx, pTop.dy);
      }
    }

    ribbonPath.moveTo(upperPts.first.dx, upperPts.first.dy);
    for (var i = 1; i < upperPts.length; i++) {
      ribbonPath.lineTo(upperPts[i].dx, upperPts[i].dy);
    }
    for (var i = lowerPts.length - 1; i >= 0; i--) {
      ribbonPath.lineTo(lowerPts[i].dx, lowerPts[i].dy);
    }
    ribbonPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          c1.withValues(alpha: 0.0),
          c1.withValues(alpha: fillAlpha),
          c2.withValues(alpha: fillAlpha),
          c2.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.25, 0.75, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawPath(ribbonPath, fillPaint);

    if (glow && energy > 0.05) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 7
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            c1.withValues(alpha: 0.0),
            c1.withValues(alpha: 0.30 * energy),
            c2.withValues(alpha: 0.30 * energy),
            c2.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawPath(topPath, glowPaint);
    }

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          c1.withValues(alpha: 0.0),
          c1.withValues(alpha: strokeAlpha),
          c2.withValues(alpha: strokeAlpha),
          c2.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.18, 0.82, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawPath(topPath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidAuroraPainter old) => true;
}
