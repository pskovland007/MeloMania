import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_theme_type.dart';
import 'glass_bars_visualizer.dart';
import 'neon_wave_visualizer.dart';
import 'vinyl_disc_visualizer.dart';

class ThemeVisualizer extends StatelessWidget {
  const ThemeVisualizer({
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
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return switch (t.themeType) {
      AppThemeType.glass => GlassBarsVisualizer(
          isPlaying: isPlaying,
          progress: progress,
          isMania: isMania,
          fullAnimations: fullAnimations,
          statusLabel: statusLabel,
        ),
      AppThemeType.neon => NeonWaveVisualizer(
          isPlaying: isPlaying,
          progress: progress,
          isMania: isMania,
          fullAnimations: fullAnimations,
          statusLabel: statusLabel,
        ),
      AppThemeType.vinyl => VinylDiscVisualizer(
          isPlaying: isPlaying,
          progress: progress,
          isMania: isMania,
          fullAnimations: fullAnimations,
          statusLabel: statusLabel,
        ),
    };
  }
}
