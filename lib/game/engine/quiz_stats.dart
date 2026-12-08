import '../../data/models/quiz_mode.dart';
import 'score_calculator.dart';

class QuizStats {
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
  }) {
    answeredCount++;
    if (!isCorrect) {
      currentStreak = 0;
      lastBreakdown = null;
      return false;
    }

    correctCount++;
    currentStreak++;
    if (currentStreak > bestStreak) bestStreak = currentStreak;
    final enteredMania = currentStreak == ScoreCalculator.maniaStreakThreshold;
    if (enteredMania) maniaActivations++;

    lastBreakdown = ScoreCalculator.calculate(
      mode: mode,
      responseTimeMs: responseTimeMs,
      usedReplay: usedReplay,
      isManiaActive: isManiaActive,
    );
    score += lastBreakdown!.totalPoints;
    return enteredMania;
  }

  void reset() {
    score = 0;
    answeredCount = 0;
    correctCount = 0;
    currentStreak = 0;
    bestStreak = 0;
    maniaActivations = 0;
    skippedTracksCount = 0;
    lastBreakdown = null;
  }
}
