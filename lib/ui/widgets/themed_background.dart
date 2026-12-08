import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/theme/app_theme_type.dart';

class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [t.bgPrimary, t.bgSecondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        if (t.themeType != AppThemeType.vinyl) ...[
          Positioned(
            top: -90,
            left: -70,
            child: _AmbientBlob(
              color: t.blobPrimary.withValues(
                alpha: t.themeType == AppThemeType.glass ? 0.24 : 0.16,
              ),
              size: 290,
            ),
          ),
          Positioned(
            bottom: -100,
            right: -60,
            child: _AmbientBlob(
              color: t.blobSecondary.withValues(
                alpha: t.themeType == AppThemeType.glass ? 0.22 : 0.15,
              ),
              size: 320,
            ),
          ),
        ] else
          Positioned(
            top: -120,
            right: -100,
            child: _AmbientBlob(
              color: t.blobPrimary.withValues(alpha: 0.11),
              size: 340,
            ),
          ),
        child,
      ],
    );
  }
}

class _AmbientBlob extends StatelessWidget {
  const _AmbientBlob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class ThemedCard extends StatelessWidget {
  const ThemedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.highlightBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlightBorder;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final radius = BorderRadius.circular(t.cardRadius);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: highlightBorder ? t.surfaceElevated : t.surface,
        borderRadius: radius,
        border: Border.all(
          color: highlightBorder ? t.accentPrimary : t.cardBorder,
          width: highlightBorder ? 1.5 : 1.0,
        ),
        boxShadow: highlightBorder ? t.accentShadow : null,
      ),
      child: child,
    );

    if (!t.useGlassBlur) return box;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: box,
      ),
    );
  }
}
