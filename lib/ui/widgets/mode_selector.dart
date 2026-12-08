import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/quiz_mode.dart';

class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final QuizMode selected;
  final ValueChanged<QuizMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < QuizMode.values.length; i++) ...[
            _ModePill(
              mode: QuizMode.values[i],
              isSelected: selected == QuizMode.values[i],
              tokens: t,
              onTap: () => onChanged(QuizMode.values[i]),
            ),
            if (i != QuizMode.values.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.mode,
    required this.isSelected,
    required this.tokens,
    required this.onTap,
  });

  final QuizMode mode;
  final bool isSelected;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? tokens.accentGradient : null,
          color: isSelected ? null : tokens.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? Colors.transparent : tokens.cardBorder,
          ),
          boxShadow: isSelected ? tokens.accentShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              mode.isChorus ? Icons.music_note_rounded : Icons.timer_rounded,
              size: 16,
              color: isSelected ? Colors.white : tokens.accentPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              mode.title,
              style: TextStyle(
                color: isSelected ? Colors.white : tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
