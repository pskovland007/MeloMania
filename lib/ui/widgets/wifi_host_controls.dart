import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_state.dart';
import '../../game/engine/duel_controller.dart';
import '../../game/wifi/wifi_buzzer_server.dart';

class WifiHostControls extends StatelessWidget {
  const WifiHostControls({
    super.key,
    required this.controller,
  });

  final DuelController controller;

  static Future<void> showQrDialog(BuildContext context, WifiBuzzerServer server) {
    final t = AppThemeTokens.of(context);
    return showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Подключить кнопки по Wi-Fi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (server.joinUrl.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: QrImageView(data: server.joinUrl, size: 190),
              ),
            const SizedBox(height: 10),
            SelectableText(
              server.joinUrl,
              style: TextStyle(color: t.accentPrimary, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: server.joinUrl));
              Navigator.of(context).pop();
            },
            child: const Text('Копировать адрес'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final phase = controller.phase;
    final responder = controller.activeResponder;

    if (phase == DuelPhase.verbalCheck && responder != null) {
      if (!controller.verbalAnswerShown) {
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: controller.showVerbalAnswer,
            style: FilledButton.styleFrom(
              backgroundColor: t.accentPrimary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.visibility_rounded),
            label: Text(
              'Показать ответ (${controller.statsOf(responder).name})',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        );
      }
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => controller.submitVerbalJudgment(false),
              style: FilledButton.styleFrom(
                backgroundColor: t.danger,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              label: const Text('Мимо', style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => controller.submitVerbalJudgment(true),
              style: FilledButton.styleFrom(
                backgroundColor: t.success,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.check_rounded, color: Colors.black),
              label: const Text('Угадал!',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      );
    }

    if (phase == DuelPhase.revealed) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: controller.nextRoundNow,
          style: FilledButton.styleFrom(
            backgroundColor: t.accentPrimary,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.skip_next_rounded),
          label: const Text('Следующий трек', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }

    // Резервные кнопки на экране ведущего (если телефон-кнопка отвалился)
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => controller.buzz(DuelPlayerId.p1),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFFF5E73)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              controller.p1.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFF5E73), fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: () => controller.buzz(DuelPlayerId.p2),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF38BDF8)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              controller.p2.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}
