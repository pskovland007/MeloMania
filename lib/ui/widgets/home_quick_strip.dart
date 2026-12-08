import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class HomeQuickStrip extends StatelessWidget {
  const HomeQuickStrip({
    super.key,
    required this.onQuickRandom,
    required this.onQuickBlitz,
    required this.onQuickSurvival,
    required this.onQuickRoulette,
  });

  final VoidCallback onQuickRandom;
  final VoidCallback onQuickBlitz;
  final VoidCallback onQuickSurvival;
  final VoidCallback onQuickRoulette;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _QuickPill(
            icon: Icons.casino_rounded,
            label: 'Случайная',
            color: t.accentPrimary,
            tokens: t,
            onTap: onQuickRandom,
          ),
          const SizedBox(width: 8),
          _QuickPill(
            icon: Icons.bolt_rounded,
            label: 'Блиц 3м',
            color: t.warning,
            tokens: t,
            onTap: onQuickBlitz,
          ),
          const SizedBox(width: 8),
          _QuickPill(
            icon: Icons.favorite_rounded,
            label: 'Выживание',
            color: t.danger,
            tokens: t,
            onTap: onQuickSurvival,
          ),
          const SizedBox(width: 8),
          _QuickPill(
            icon: Icons.autorenew_rounded,
            label: 'Рулетка',
            color: t.accentSecondary,
            tokens: t,
            onTap: onQuickRoulette,
          ),
        ],
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.42)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
