import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../game/engine/quiz_stats.dart';
import '../../game/engine/score_calculator.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/round_history_list.dart';
import '../widgets/themed_background.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.title,
    required this.config,
    required this.score,
    required this.correctCount,
    required this.answeredCount,
    required this.bestStreak,
    required this.maniaActivations,
    required this.onPlayAgain,
    this.history = const [],
  });

  final String title;
  final MatchConfig config;
  final int score;
  final int correctCount;
  final int answeredCount;
  final int bestStreak;
  final int maniaActivations;
  final VoidCallback onPlayAgain;
  final List<RoundTrackRecord> history;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final accuracy = answeredCount == 0 ? 0.0 : (correctCount / answeredCount) * 100.0;
    final rank = ScoreCalculator.rankForAccuracy(accuracy);
    final celebrate = answeredCount > 0 && accuracy >= 90;

    return Scaffold(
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
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                gradient: t.accentGradient,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: t.accentShadow,
                              ),
                              child: Text(rank.badgeLabel,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900)),
                            ),
                            const SizedBox(height: 14),
                            ShaderMask(
                              shaderCallback: (b) => t.accentGradient.createShader(b),
                              child: Text(rank.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white)),
                            ),
                            const SizedBox(height: 8),
                            Text(rank.subtitle,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: t.textSecondary, height: 1.35)),
                            const SizedBox(height: 14),
                            Text('$title • ${config.rulesBadge}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.9,
                        children: [
                          _tile(t, 'Очки', '$score', Icons.stars_rounded),
                          _tile(t, 'Точность', '${accuracy.round()}% ($correctCount/$answeredCount)',
                              Icons.check_circle_rounded),
                          _tile(t, 'Лучший стрик', '$bestStreak',
                              Icons.local_fire_department_rounded),
                          _tile(t, 'МАНИЯ ×2', '$maniaActivations', Icons.bolt_rounded),
                        ],
                      ),
                      if (history.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        RoundHistoryList(records: history),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                              style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14)),
                              icon: const Icon(Icons.home_rounded),
                              label: const Text('На главную'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: onPlayAgain,
                              style: FilledButton.styleFrom(
                                backgroundColor: t.accentPrimary,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('Сыграть ещё',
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
            if (celebrate) const Positioned.fill(child: ConfettiBurst()),
          ],
        ),
      ),
    );
  }

  Widget _tile(AppThemeTokens t, String label, String value, IconData icon) => ThemedCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: t.accentPrimary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: TextStyle(color: t.textSecondary, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
      );
}
