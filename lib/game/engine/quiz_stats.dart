import '../../data/models/quiz_mode.dart';
import 'score_calculator.dart';

class QuizStats {
  QuizStats({int initialLives = 3})
      : maxLives = initialLives,
        livesRemaining = initialLives;

  final int maxLives;
  int livesRemaining;
  int score = 0;
  int answeredCount = 0;
  int correctCount = 0;
  int currentStreak = 0;
  int bestStreak = 0;
  int maniaActivations = 0;
  int skippedTracksCount = 0;
  ScoreBreakdown? lastBreakdown;

  bool get isManiaActive => currentStreak >= ScoreCalculator.maniaStreakThreshold;
  double get accuracyPercent =>
      answeredCount == 0 ? 0.0 : (correctCount / answeredCount) * 100.0;

  bool recordAnswer({
    required bool isCorrect,
    required QuizMode mode,
    required int responseTimeMs,
    required bool usedReplay,
    required int extensionsUsed,
    required bool isSurvival,
    bool isBlitz = false,
  }) {
    answeredCount++;
    if (!isCorrect) {
      currentStreak = 0;
      lastBreakdown = null;
      if (isSurvival && livesRemaining > 0) livesRemaining--;
      return false;
    }

    correctCount++;
    currentStreak++;
    if (currentStreak > bestStreak) bestStreak = currentStreak;
    final enteredMania = currentStreak == ScoreCalculator.maniaStreakThreshold;
    if (enteredMania) maniaActivations++;

    lastBreakdown = isBlitz
        ? ScoreCalculator.calculateBlitz(
            elapsedMs: responseTimeMs,
            isManiaActive: isManiaActive,
          )
        : ScoreCalculator.calculate(
            mode: mode,
            responseTimeMs: responseTimeMs,
            usedReplay: usedReplay,
            extensionsUsed: extensionsUsed,
            isManiaActive: isManiaActive,
          );
    score += lastBreakdown!.totalPoints;
    return enteredMania;
  }
}
