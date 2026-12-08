import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../game/engine/score_calculator.dart';
import '../widgets/themed_background.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.playlist,
    required this.mode,
    required this.score,
    required this.correctCount,
    required this.answeredCount,
    required this.bestStreak,
    required this.maniaActivations,
    required this.onPlayAgain,
  });

  final PlaylistModel playlist;
  final QuizMode mode;
  final int score;
  final int correctCount;
  final int answeredCount;
  final int bestStreak;
  final int maniaActivations;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final accuracy = answeredCount == 0 ? 0.0 : (correctCount / answeredCount) * 100.0;
    final rank = ScoreCalculator.rankForAccuracy(accuracy);

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  ThemedCard(
                    highlightBorder: true,
                    padding: const EdgeInsets.all(24),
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
                                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(height: 14),
                        ShaderMask(
                          shaderCallback: (b) => t.accentGradient.createShader(b),
                          child: Text(rank.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                        ),
                        const SizedBox(height: 8),
                        Text(rank.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: t.textSecondary, height: 1.35)),
                        const SizedBox(height: 14),
                        Text('${playlist.title} • ${mode.title}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: t.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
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
                      _tile(t, 'Лучший стрик', '$bestStreak', Icons.local_fire_department_rounded),
                      _tile(t, 'МАНИЯ ×2', '$maniaActivations', Icons.bolt_rounded),
                    ],
                  ),
                  const SizedBox(height: 22),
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
