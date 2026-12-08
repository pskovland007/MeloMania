import 'package:flutter/material.dart';
import '../../core/storage/stats_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import 'themed_background.dart';

class AchievementTile extends StatelessWidget {
  const AchievementTile({super.key, required this.achievement});

  final AchievementDef achievement;

  IconData _icon() => switch (achievement.iconName) {
        'play' => Icons.play_circle_rounded,
        'target' => Icons.gps_fixed_rounded,
        'bolt' => Icons.bolt_rounded,
        'fire' => Icons.local_fire_department_rounded,
        'trophy' => Icons.emoji_events_rounded,
        'timer' => Icons.timer_rounded,
        'heart' => Icons.favorite_rounded,
        'duel' => Icons.people_alt_rounded,
        'check' => Icons.task_alt_rounded,
        _ => Icons.stars_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final unlocked = achievement.unlocked;

    return Opacity(
      opacity: unlocked ? 1.0 : 0.48,
      child: ThemedCard(
        highlightBorder: unlocked,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: unlocked ? t.accentGradient : null,
                color: unlocked ? null : t.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _icon(),
                color: unlocked ? Colors.white : t.textSecondary,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    achievement.description,
                    style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            Icon(
              unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
              color: unlocked ? t.success : t.textSecondary,
              size: 19,
            ),
          ],
        ),
      ),
    );
  }
}
