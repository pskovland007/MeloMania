import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/duel_state.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/themed_background.dart';

class DuelResultScreen extends StatelessWidget {
  const DuelResultScreen({
    super.key,
    required this.title,
    required this.config,
    required this.p1,
    required this.p2,
    required this.onRematch,
    this.onExit,
  });

  final String title;
  final DuelConfig config;
  final DuelPlayerStats p1;
  final DuelPlayerStats p2;
  final VoidCallback onRematch;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final hasWinner = p1.score != p2.score;
    final headline = p1.score > p2.score
        ? 'Победил ${p1.name}!'
        : (p2.score > p1.score ? 'Победил ${p2.name}!' : 'Боевая ничья!');

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) onExit?.call();
      },
      child: Scaffold(
        body: ThemedBackground(
          child: Stack(
            children: [
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const SizedBox(height: 10),
                        ThemedCard(
                          highlightBorder: true,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              Icon(Icons.emoji_events_rounded, color: t.warning, size: 46),
                              const SizedBox(height: 10),
                              ShaderMask(
                                shaderCallback: (b) => t.accentGradient.createShader(b),
                                child: Text(
                                  headline,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 28,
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
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _playerCard(
                                  t, p1, const Color(0xFFFF5E73), p1.score >= p2.score),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _playerCard(
                                  t, p2, const Color(0xFF38BDF8), p2.score >= p1.score),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  onExit?.call();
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
              if (hasWinner) const Positioned.fill(child: ConfettiBurst()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerCard(
    AppThemeTokens t,
    DuelPlayerStats s,
    Color color,
    bool isLeader,
  ) {
    return ThemedCard(
      highlightBorder: isLeader,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(s.name,
              style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${s.score}',
              style: TextStyle(color: t.textPrimary, fontSize: 32, fontWeight: FontWeight.w900)),
          const Divider(height: 18),
          _statRow(t, 'Верно', '${s.correctCount}'),
          _statRow(t, 'Ошибок', '${s.wrongCount}'),
          _statRow(t, 'Перехватов', '${s.stealsCount}'),
          _statRow(t, 'Лучший стрик', '${s.bestStreak}'),
        ],
      ),
    );
  }

  Widget _statRow(AppThemeTokens t, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: t.textSecondary, fontSize: 12)),
          Text(value,
              style: TextStyle(color: t.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
