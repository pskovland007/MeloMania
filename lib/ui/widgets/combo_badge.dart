import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../game/engine/score_calculator.dart';

class ComboBadge extends StatefulWidget {
  const ComboBadge({super.key, required this.streak});

  final int streak;

  @override
  State<ComboBadge> createState() => _ComboBadgeState();
}

class _ComboBadgeState extends State<ComboBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
      lowerBound: 0.96,
      upperBound: 1.06,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    if (widget.streak <= 0) return const SizedBox.shrink();

    final isMania = widget.streak >= ScoreCalculator.maniaStreakThreshold;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: isMania ? t.accentGradient : null,
        color: isMania ? null : t.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isMania ? Colors.white24 : t.cardBorder),
        boxShadow: isMania ? t.accentShadow : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMania ? Icons.bolt_rounded : Icons.local_fire_department_rounded,
            size: 16,
            color: isMania ? Colors.white : t.warning,
          ),
          const SizedBox(width: 4),
          Text(
            isMania ? 'МАНИЯ ×2 • ${widget.streak}' : 'Серия ${widget.streak}',
            style: TextStyle(
              color: isMania ? Colors.white : t.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: isMania ? 0.4 : 0,
            ),
          ),
        ],
      ),
    );

    if (!isMania) return badge;
    return ScaleTransition(scale: _pulse, child: badge);
  }
}
