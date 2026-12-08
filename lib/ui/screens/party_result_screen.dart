import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/party_models.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/themed_background.dart';

class PartyResultScreen extends StatelessWidget {
  const PartyResultScreen({
    super.key,
    required this.title,
    required this.config,
    required this.leaderboard,
    required this.onRematch,
    required this.onExit,
  });

  final String title;
  final DuelConfig config;
  final List<PartyTeam> leaderboard;
  final VoidCallback onRematch;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final winner = leaderboard.isNotEmpty ? leaderboard.first : null;
    final hasClearWinner = leaderboard.length >= 2 &&
        leaderboard[0].score > leaderboard[1].score;
    final headline = winner == null
        ? 'Матч завершён!'
        : (hasClearWinner || leaderboard.length == 1
            ? '${winner.emoji} Победила команда «${winner.name}»!'
            : 'Боевая ничья на вершине!');

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) onExit();
      },
      child: Scaffold(
        body: ThemedBackground(
          child: Stack(
            children: [
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        ThemedCard(
                          highlightBorder: true,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              Icon(Icons.emoji_events_rounded, color: t.warning, size: 48),
                              const SizedBox(height: 10),
                              ShaderMask(
                                shaderCallback: (b) => t.accentGradient.createShader(b),
                                child: Text(
                                  headline,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$title • ${config.rulesBadge}',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: t.textSecondary, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < leaderboard.length; i++) ...[
                          _rankRow(t, i + 1, leaderboard[i]),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  onExit();
                                  Navigator.of(context).popUntil((r) => r.isFirst);
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                icon: const Icon(Icons.home_rounded),
                                label: const Text('На главную'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: onRematch,
                                style: FilledButton.styleFrom(
                                  backgroundColor: t.accentPrimary,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                icon: const Icon(Icons.replay_rounded),
                                label: const Text('Реванш',
                                    style: TextStyle(fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (winner != null && winner.score > 0)
                const Positioned.fill(child: ConfettiBurst()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rankRow(AppThemeTokens t, int place, PartyTeam team) {
    final medal = switch (place) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '#$place',
    };

    return ThemedCard(
      highlightBorder: place == 1,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              medal,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: place <= 3 ? 20 : 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: team.color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: team.color),
            ),
            child: Text(team.emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: team.color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Верно: ${team.correctCount} • Ошибок: ${team.wrongCount} • Стрик: ${team.bestStreak}',
                  style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                ),
              ],
            ),
          ),
          Text(
            '${team.score}',
            style: TextStyle(
              color: t.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
