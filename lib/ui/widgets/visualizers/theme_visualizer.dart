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
    this.showProgressBar = true,
    this.showStatusLabel = true,
  });

  final bool isPlaying;
  final double progress;
  final bool isMania;
  final bool fullAnimations;
  final String statusLabel;
  final bool showProgressBar;
  final bool showStatusLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final clampedProgress = progress.clamp(0.0, 1.0);

    final visual = switch (t.themeType) {
      AppThemeType.glass => GlassBarsVisualizer(
          isPlaying: isPlaying,
          isMania: isMania,
          fullAnimations: fullAnimations,
        ),
      AppThemeType.neon => NeonWaveVisualizer(
          isPlaying: isPlaying,
          isMania: isMania,
          fullAnimations: fullAnimations,
        ),
      AppThemeType.vinyl => VinylDiscVisualizer(
          isPlaying: isPlaying,
          isMania: isMania,
          fullAnimations: fullAnimations,
          progress: clampedProgress,
        ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: visual),
        if (showProgressBar) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: clampedProgress,
              minHeight: 4.5,
              color: t.accentPrimary,
              backgroundColor: Colors.white.withValues(alpha: 0.10),
            ),
          ),
        ],
        if (showStatusLabel && statusLabel.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            statusLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
