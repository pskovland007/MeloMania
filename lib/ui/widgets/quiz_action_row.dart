import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../game/engine/quiz_controller.dart';

class QuizActionRow extends StatelessWidget {
  const QuizActionRow({super.key, required this.controller});

  final QuizController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final revealed = controller.phase == QuizPhase.revealed;
    final showFinish = (controller.config.isInfiniteTracks || controller.config.isTimed) &&
        controller.stats.answeredCount > 0;
    final darkBtnFill = Color.alphaBlend(t.surface, t.bgSecondary);

    return SizedBox(
      height: 44,
      child: Row(
        children: [
          if (!revealed && !controller.isBlitz) ...[
            FilledButton.tonalIcon(
              onPressed: controller.canExtend ? controller.extendClip : null,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
              label: Text(
                controller.extensionsUsed > 0
                    ? '${controller.activeClipMode.extendLabel} (${controller.extensionsUsed}/${QuizController.maxExtensionsPerTrack})'
                    : controller.activeClipMode.extendLabel,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: controller.isAudioPlaying ? null : controller.replayClip,
              style: OutlinedButton.styleFrom(
                backgroundColor: darkBtnFill,
                side: BorderSide(color: t.cardBorder, width: 1.0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              ),
              icon: const Icon(Icons.replay_rounded, size: 17),
              label: const Text('Повтор', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ],
          if (revealed)
            FilledButton.icon(
              onPressed: controller.nextRound,
              style: FilledButton.styleFrom(
                backgroundColor: t.accentPrimary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              icon: const Icon(Icons.skip_next_rounded, size: 19),
              label: const Text('Следующий трек', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          const Spacer(),
          if (showFinish)
            TextButton.icon(
              onPressed: controller.finishEarly,
              style: TextButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.flag_rounded, size: 16),
              label: const Text('Итоги', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}
