import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class AnimatedScoreBadge extends StatefulWidget {
  const AnimatedScoreBadge({super.key, required this.score});

  final int score;

  @override
  State<AnimatedScoreBadge> createState() => _AnimatedScoreBadgeState();
}

class _AnimatedScoreBadgeState extends State<AnimatedScoreBadge> {
  int _prevScore = 0;

  @override
  void initState() {
    super.initState();
    _prevScore = widget.score;
  }

  @override
  void didUpdateWidget(covariant AnimatedScoreBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _prevScore = oldWidget.score;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final gained = widget.score > _prevScore;

    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: _prevScore, end: widget.score),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (_, value, __) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: gained
                ? t.accentPrimary.withValues(alpha: 0.22)
                : t.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: gained ? t.accentPrimary : t.cardBorder),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: t.accentPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
            ),
          ),
        );
      },
    );
  }
}
