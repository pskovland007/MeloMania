import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_state.dart';
import '../../game/engine/duel_controller.dart';

class DuelCenterStrip extends StatelessWidget {
  const DuelCenterStrip({
    super.key,
    required this.controller,
    required this.onExit,
  });

  final DuelController controller;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final q = controller.currentQuestion;
    final roundText = q?.roundLabel ?? 'MeloDuel';

    final centerText = switch (controller.phase) {
      DuelPhase.countdown => 'СТАРТ ЧЕРЕЗ ${controller.countdownValue}...',
      DuelPhase.listening => controller.isPaused ? 'ПАУЗА' : 'СЛУШАЕМ • ЖМИ!',
      DuelPhase.answering =>
        'Отвечает ${controller.statsOf(controller.activeResponder!).name}',
      DuelPhase.verbalCheck =>
        'Вслух: ${controller.statsOf(controller.activeResponder!).name}',
      DuelPhase.revealed => controller.lastOutcome?.message ?? 'Итог раунда',
      DuelPhase.loadingPool || DuelPhase.loadingTrack => 'Загрузка...',
      _ => roundText,
    };

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: t.bgSecondary.withValues(alpha: 0.92),
        border: Border.symmetric(horizontal: BorderSide(color: t.cardBorder)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Выйти из дуэли',
            visualDensity: VisualDensity.compact,
            onPressed: onExit,
            icon: Icon(Icons.close_rounded, color: t.textSecondary, size: 20),
          ),
          if (controller.timerLabel != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: t.warning.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: t.warning.withValues(alpha: 0.5)),
              ),
              child: Text(
                controller.timerLabel!,
                style: TextStyle(
                  color: t.warning,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  centerText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: controller.phase == DuelPhase.countdown
                        ? t.warning
                        : t.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${controller.resolvedTitle} • $roundText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.textSecondary, fontSize: 10.5),
                ),
              ],
            ),
          ),
          if (controller.phase == DuelPhase.revealed)
            IconButton(
              tooltip: 'Следующий трек',
              visualDensity: VisualDensity.compact,
              onPressed: controller.nextRoundNow,
              icon: Icon(Icons.skip_next_rounded, color: t.accentPrimary),
            )
          else
            IconButton(
              tooltip: controller.isPaused ? 'Продолжить' : 'Пауза',
              visualDensity: VisualDensity.compact,
              onPressed: controller.togglePause,
              icon: Icon(
                controller.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                color: t.textPrimary,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
