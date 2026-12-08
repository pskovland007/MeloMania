import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import 'combo_badge.dart';

class QuizTopBar extends StatelessWidget {
  const QuizTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.score,
    required this.streak,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final int score;
  final int streak;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: 'Выйти',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              Text(subtitle, style: TextStyle(color: t.textSecondary, fontSize: 12)),
            ],
          ),
        ),
        ComboBadge(streak: streak),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: t.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: t.cardBorder),
          ),
          child: Text(
            '$score',
            style: TextStyle(color: t.accentPrimary, fontWeight: FontWeight.w900, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
