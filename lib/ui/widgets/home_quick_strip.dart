import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class HomeQuickStrip extends StatelessWidget {
  const HomeQuickStrip({
    super.key,
    required this.onQuickRandom,
    required this.onQuickBlitz,
    required this.onQuickSurvival,
    required this.onQuickRoulette,
    required this.onQuickGuessYear,
    this.mistakesCount = 0,
    this.onQuickMistakes,
  });

  final VoidCallback onQuickRandom;
  final VoidCallback onQuickBlitz;
  final VoidCallback onQuickSurvival;
  final VoidCallback onQuickRoulette;
  final VoidCallback onQuickGuessYear;
  final int mistakesCount;
  final VoidCallback? onQuickMistakes;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuickPill(
            icon: Icons.casino_rounded,
            label: 'Случайная',
            color: t.accentPrimary,
            tokens: t,
            onTap: onQuickRandom,
          ),
          const SizedBox(width: 7),
          _QuickPill(
            icon: Icons.bolt_rounded,
            label: 'Блиц 3м',
            color: t.warning,
            tokens: t,
            onTap: onQuickBlitz,
          ),
          const SizedBox(width: 7),
          _QuickPill(
            icon: Icons.calendar_month_rounded,
            label: 'Угадай год',
            color: const Color(0xFF22C55E),
            tokens: t,
            onTap: onQuickGuessYear,
          ),
          const SizedBox(width: 7),
          _QuickPill(
            icon: Icons.favorite_rounded,
            label: 'Выживание',
            color: t.danger,
            tokens: t,
            onTap: onQuickSurvival,
          ),
          const SizedBox(width: 7),
          _QuickPill(
            icon: Icons.autorenew_rounded,
            label: 'Рулетка',
            color: t.accentSecondary,
            tokens: t,
            onTap: onQuickRoulette,
          ),
          if (mistakesCount > 0 && onQuickMistakes != null) ...[
            const SizedBox(width: 7),
            _QuickPill(
              icon: Icons.psychology_rounded,
              label: 'Ошибки ($mistakesCount)',
              color: const Color(0xFFA855F7),
              tokens: t,
              onTap: onQuickMistakes!,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickPill extends StatefulWidget {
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
  State<_QuickPill> createState() => _QuickPillState();
}

class _QuickPillState extends State<_QuickPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = Color.alphaBlend(
      widget.color.withValues(alpha: _hovered ? 0.22 : 0.12),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.color.withValues(alpha: _hovered ? 0.72 : 0.38),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: widget.color),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
