import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/track_model.dart';
import '../../game/engine/score_calculator.dart';

class QuizRevealCard extends StatelessWidget {
  const QuizRevealCard({
    super.key,
    required this.track,
    required this.isCorrect,
    required this.breakdown,
  });

  final TrackModel track;
  final bool isCorrect;
  final ScoreBreakdown? breakdown;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final statusColor = isCorrect ? t.success : t.danger;
    final pts = breakdown?.totalPoints ?? 0;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: track.coverUrl != null
              ? Image.network(
                  track.coverUrl!,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallbackCover(t),
                )
              : _fallbackCover(t),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    isCorrect ? Icons.check_circle_rounded : Icons.close_rounded,
                    color: statusColor,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isCorrect ? 'Верно! +$pts очков' : 'Не угадал',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (breakdown != null && breakdown!.maniaMultiplier > 1) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: t.accentGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '×2',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                track.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fallbackCover(AppThemeTokens t) => Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          gradient: t.accentGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.album_rounded, color: Colors.white, size: 38),
      );
}
