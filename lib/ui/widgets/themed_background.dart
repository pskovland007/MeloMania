import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [t.bgPrimary, t.bgSecondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.85, -0.9),
                  radius: 1.05,
                  colors: [
                    t.accentPrimary.withValues(alpha: 0.13),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.9, 0.95),
                  radius: 1.05,
                  colors: [
                    t.accentSecondary.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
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
    final baseFill = Color.alphaBlend(t.surface, t.bgSecondary);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: baseFill.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(t.cardRadius),
        border: Border.all(
          color: highlightBorder
              ? t.accentPrimary.withValues(alpha: 0.65)
              : t.cardBorder,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          if (highlightBorder)
            BoxShadow(
              color: t.accentPrimary.withValues(alpha: 0.12),
              blurRadius: 14,
            ),
        ],
      ),
      child: child,
    );
  }
}
