import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

class GlassBarsVisualizer extends StatefulWidget {
  const GlassBarsVisualizer({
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
  State<GlassBarsVisualizer> createState() => _GlassBarsVisualizerState();
}

class _GlassBarsVisualizerState extends State<GlassBarsVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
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
    final barCount = widget.fullAnimations ? 18 : 10;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 112,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final phase = _controller.value * 2 * pi * (widget.isMania ? 2.0 : 1.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(barCount, (i) {
                  final centerWeight = 1.0 - ((i - (barCount - 1) / 2).abs() / (barCount / 2));
                  final wave = widget.isPlaying
                      ? (0.5 + 0.5 * sin(phase + i * 0.65)) * (widget.fullAnimations ? 1.0 : 0.6)
                      : 0.14;
                  final maniaBoost = widget.isMania && widget.isPlaying ? 1.22 : 1.0;
                  final height = (18 + 86 * wave * (0.45 + 0.55 * centerWeight) * maniaBoost)
                      .clamp(12.0, 108.0);

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      width: widget.fullAnimations ? 9 : 13,
                      height: height,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [t.accentSecondary, t.accentPrimary],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: widget.isPlaying && widget.isMania ? t.accentShadow : null,
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: widget.progress.clamp(0.0, 1.0),
            minHeight: 6,
            color: t.accentPrimary,
            backgroundColor: t.cardBorder,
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
