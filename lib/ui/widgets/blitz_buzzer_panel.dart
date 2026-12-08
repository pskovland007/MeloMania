import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../game/engine/score_calculator.dart';

class BlitzBuzzerPanel extends StatelessWidget {
  const BlitzBuzzerPanel({
    super.key,
    required this.elapsedMs,
    required this.isMania,
    required this.onBuzz,
  });

  final int elapsedMs;
  final bool isMania;
  final VoidCallback onBuzz;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final basePts = ScoreCalculator.potentialBlitzPoints(elapsedMs);
    final displayPts = isMania ? basePts * 2 : basePts;
    final decayProgress = (1.0 - (elapsedMs.clamp(0, 25000) / 25000.0)).clamp(0.0, 1.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Чем быстрее — тем больше очков',
              style: TextStyle(color: t.textSecondary, fontSize: 12),
            ),
            Text(
              '+$displayPts очков',
              style: TextStyle(
                color: t.accentPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: decayProgress,
            minHeight: 7,
            color: decayProgress > 0.4 ? t.accentPrimary : t.warning,
            backgroundColor: t.cardBorder,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 82,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: t.accentGradient,
              borderRadius: BorderRadius.circular(t.cardRadius),
              boxShadow: t.accentShadow,
            ),
            child: ElevatedButton.icon(
              onPressed: onBuzz,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(t.cardRadius),
                ),
              ),
              icon: const Icon(Icons.bolt_rounded, size: 30),
              label: const Text(
                'ЗНАЮ! ОТВЕТИТЬ',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.6),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
