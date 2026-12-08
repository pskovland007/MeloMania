import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class DynamicCoverBackdrop extends StatelessWidget {
  const DynamicCoverBackdrop({
    super.key,
    required this.coverUrl,
    required this.child,
    this.intensity = 0.28,
  });

  final String? coverUrl;
  final Widget child;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final hasCover = coverUrl != null && coverUrl!.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 520),
          child: hasCover
              ? SizedBox.expand(
                  key: ValueKey(coverUrl),
                  child: ClipRect(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                      child: Opacity(
                        opacity: intensity.clamp(0.0, 0.5),
                        child: Image.network(
                          coverUrl!,
                          fit: BoxFit.cover,
                          cacheWidth: 160,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('empty')),
        ),
        if (hasCover)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    t.bgPrimary.withValues(alpha: 0.62),
                    t.bgSecondary.withValues(alpha: 0.78),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
