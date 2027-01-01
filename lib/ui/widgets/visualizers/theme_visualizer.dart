import 'package:flutter/foundation.dart';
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
    this.progressListenable,
    this.invertProgress = false,
    this.showProgressBar = true,
    this.showStatusLabel = true,
  });

  final bool isPlaying;
  final double progress;
  final ValueListenable<double>? progressListenable;
  final bool invertProgress;
  final bool isMania;
  final bool fullAnimations;
  final String statusLabel;
  final bool showProgressBar;
  final bool showStatusLabel;

  double _normalize(double raw) {
    final v = invertProgress ? (1.0 - raw) : raw;
    return v.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);

    Widget buildVisual(double p) {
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
            progress: p,
          ),
      };
      return RepaintBoundary(child: Center(child: visual));
    }

    Widget buildProgressBar(double p) => ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: p,
            minHeight: 4.5,
            color: t.accentPrimary,
            backgroundColor: Colors.white.withValues(alpha: 0.10),
          ),
        );

    final isVinyl = t.themeType == AppThemeType.vinyl;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (progressListenable != null && isVinyl)
          ValueListenableBuilder<double>(
            valueListenable: progressListenable!,
            builder: (_, val, __) => buildVisual(_normalize(val)),
          )
        else
          buildVisual(_normalize(progress)),
        if (showProgressBar) ...[
          const SizedBox(height: 8),
          if (progressListenable != null)
            ValueListenableBuilder<double>(
              valueListenable: progressListenable!,
              builder: (_, val, __) => buildProgressBar(_normalize(val)),
            )
          else
            buildProgressBar(_normalize(progress)),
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
