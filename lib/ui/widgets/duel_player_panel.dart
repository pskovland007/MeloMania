import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_state.dart';
import '../../game/engine/duel_controller.dart';
import 'answer_button.dart';

class DuelPlayerPanel extends StatelessWidget {
  const DuelPlayerPanel({
    super.key,
    required this.controller,
    required this.playerId,
    required this.accentColor,
    required this.showKeyHint,
    required this.keyLabel,
    required this.showCovers,
    required this.largeFont,
  });

  final DuelController controller;
  final DuelPlayerId playerId;
  final Color accentColor;
  final bool showKeyHint;
  final String keyLabel;
  final bool showCovers;
  final bool largeFont;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final stats = controller.statsOf(playerId);
    final isResponding = controller.activeResponder == playerId;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: isResponding ? 0.22 : 0.08),
            t.bgPrimary.withValues(alpha: 0.45),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(t, stats),
          const SizedBox(height: 8),
          Expanded(child: _body(t, stats, isResponding)),
        ],
      ),
    );
  }

  Widget _header(AppThemeTokens t, DuelPlayerStats stats) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            stats.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (stats.streak >= 2) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: t.warning.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '🔥 ${stats.streak}',
              style: TextStyle(color: t.warning, fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.65)),
          ),
          child: Text(
            '${stats.score}',
            style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }

  Widget _body(AppThemeTokens t, DuelPlayerStats stats, bool isResponding) {
    final phase = controller.phase;
    final q = controller.currentQuestion;

    if (phase == DuelPhase.revealed && q != null) {
      return _revealSummary(t, q.targetTrack.title, q.targetTrack.artist);
    }

    if (phase == DuelPhase.answering && isResponding && q != null) {
      return Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: ValueListenableBuilder<double>(
              valueListenable: controller.answerProgressNotifier,
              builder: (_, p, __) => LinearProgressIndicator(
                value: p,
                minHeight: 6,
                color: p > 0.35 ? accentColor : t.danger,
                backgroundColor: t.cardBorder,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: q.options.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, idx) => AnswerButton(
                index: idx,
                track: q.options[idx],
                state: AnswerVisualState.idle,
                largeFont: largeFont,
                showCover: showCovers,
                answerStyle: controller.config.answerStyle,
                compact: true,
                onTap: () => controller.submitOption(playerId, idx),
              ),
            ),
          ),
        ],
      );
    }

    if (phase == DuelPhase.verbalCheck && isResponding && q != null) {
      return _verbalPanel(t, q.targetTrack.title, q.targetTrack.artist);
    }

    if ((phase == DuelPhase.answering || phase == DuelPhase.verbalCheck) && !isResponding) {
      return _statusCard(
        t,
        icon: Icons.lock_clock_rounded,
        color: t.textSecondary,
        title: 'Отвечает соперник...',
        subtitle: 'Если ошибётся — сможешь перехватить!',
      );
    }

    if (stats.lockedOutForTrack) {
      return _statusCard(
        t,
        icon: Icons.block_rounded,
        color: t.danger,
        title: 'Промах на этом треке',
        subtitle: 'Ход перешёл сопернику',
      );
    }

    if (stats.isFrozenNow) {
      final sec = (stats.freezeRemainingMs / 1000).toStringAsFixed(1);
      return _statusCard(
        t,
        icon: Icons.ac_unit_rounded,
        color: t.warning,
        title: 'ФАЛЬСТАРТ!',
        subtitle: 'Заморозка $sec сек',
      );
    }

    return _buzzerButton(t, phase == DuelPhase.countdown);
  }

  Widget _buzzerButton(AppThemeTokens t, bool isCountdown) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => controller.buzz(playerId),
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: isCountdown
                  ? [t.surfaceElevated, t.surface]
                  : [accentColor, accentColor.withValues(alpha: 0.7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: isCountdown ? t.cardBorder : Colors.white24,
              width: 1.5,
            ),
            boxShadow: isCountdown
                ? null
                : [BoxShadow(color: accentColor.withValues(alpha: 0.35), blurRadius: 20)],
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isCountdown ? '${controller.countdownValue}' : 'ЗНАЮ!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isCountdown ? 44 : 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isCountdown
                      ? 'Жди старта — не жми раньше!'
                      : (showKeyHint ? 'Клавиша [ $keyLabel ] или клик' : 'Жми первым!'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _verbalPanel(AppThemeTokens t, String title, String artist) {
    if (!controller.verbalAnswerShown) {
      return Center(
        child: FilledButton.icon(
          onPressed: controller.showVerbalAnswer,
          style: FilledButton.styleFrom(
            backgroundColor: accentColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
          icon: const Icon(Icons.visibility_rounded),
          label: const Text('Показать ответ', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
        Text(artist,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: t.textSecondary, fontSize: 13)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => controller.submitVerbalJudgment(false),
                style: FilledButton.styleFrom(backgroundColor: t.danger),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                label: const Text('Мимо', style: TextStyle(color: Colors.white)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => controller.submitVerbalJudgment(true),
                style: FilledButton.styleFrom(backgroundColor: t.success),
                icon: const Icon(Icons.check_rounded, color: Colors.black),
                label: const Text('Угадал!',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _revealSummary(AppThemeTokens t, String title, String artist) {
    final won = controller.lastOutcome?.winner == playerId;
    final color = won ? t.success : t.textSecondary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(won ? Icons.emoji_events_rounded : Icons.music_note_rounded, color: color, size: 30),
          const SizedBox(height: 6),
          Text(title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
          Text(artist,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.textSecondary, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _statusCard(
    AppThemeTokens t, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(title,
                style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(color: t.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
