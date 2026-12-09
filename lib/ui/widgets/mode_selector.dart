import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/quiz_mode.dart';

class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final QuizMode selected;
  final ValueChanged<QuizMode> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final baseFill = Color.alphaBlend(t.surface, t.bgSecondary);

    if (compact) {
      return Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: baseFill,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: t.cardBorder, width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in QuizMode.values)
              _SegmentedItem(
                mode: mode,
                isSelected: selected == mode,
                tokens: t,
                onTap: () => onChanged(mode),
              ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < QuizMode.values.length; i++) ...[
            _ModePill(
              mode: QuizMode.values[i],
              isSelected: selected == QuizMode.values[i],
              baseFill: baseFill,
              tokens: t,
              onTap: () => onChanged(QuizMode.values[i]),
            ),
            if (i != QuizMode.values.length - 1) const SizedBox(width: 7),
          ],
        ],
      ),
    );
  }
}

class _SegmentedItem extends StatefulWidget {
  const _SegmentedItem({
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
  State<_SegmentedItem> createState() => _SegmentedItemState();
}

class _SegmentedItemState extends State<_SegmentedItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final active = widget.isSelected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? t.accentGradient : null,
            color: active
                ? null
                : (_hovered ? Colors.white.withValues(alpha: 0.06) : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            widget.mode.title,
            style: TextStyle(
              color: active ? Colors.white : t.textSecondary,
              fontSize: 12,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.mode,
    required this.isSelected,
    required this.baseFill,
    required this.tokens,
    required this.onTap,
  });

  final QuizMode mode;
  final bool isSelected;
  final Color baseFill;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  IconData _iconFor(QuizMode m) {
    if (m.isFlash) return Icons.flash_on_rounded;
    if (m.isChorus) return Icons.music_note_rounded;
    return Icons.timer_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          decoration: BoxDecoration(
            gradient: isSelected ? tokens.accentGradient : null,
            color: isSelected ? null : baseFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? Colors.transparent : tokens.cardBorder,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconFor(mode),
                size: 14,
                color: isSelected ? Colors.white : tokens.accentPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                mode.title,
                style: TextStyle(
                  color: isSelected ? Colors.white : tokens.textPrimary,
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
