import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import 'animated_score_badge.dart';
import 'combo_badge.dart';

class QuizTopBar extends StatelessWidget {
  const QuizTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.score,
    required this.streak,
    required this.onBack,
    this.timerLabel,
    this.lowTime = false,
    this.livesRemaining,
    this.maxLives = 3,
  });

  final String title;
  final String subtitle;
  final int score;
  final int streak;
  final VoidCallback onBack;
  final String? timerLabel;
  final bool lowTime;
  final int? livesRemaining;
  final int maxLives;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final timerColor = lowTime ? t.danger : t.warning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 38,
              height: 38,
              child: IconButton.filledTonal(
                tooltip: 'Выйти',
                padding: EdgeInsets.zero,
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  height: 1.18,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (timerLabel != null) ...[
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: timerColor.withValues(alpha: lowTime ? 0.24 : 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: timerColor.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: timerColor),
                    const SizedBox(width: 4),
                    Text(
                      timerLabel!,
                      style: TextStyle(
                        color: timerColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (livesRemaining != null) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(maxLives, (i) {
                  final alive = i < livesRemaining!;
                  return Icon(
                    alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 17,
                    color: alive ? t.danger : t.textSecondary.withValues(alpha: 0.4),
                  );
                }),
              ),
              const SizedBox(width: 6),
            ],
            ComboBadge(streak: streak),
            if (streak > 0) const SizedBox(width: 6),
            AnimatedScoreBadge(score: score),
          ],
        ),
      ],
    );
  }
}
