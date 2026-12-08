import '../../data/models/quiz_mode.dart';
import '../../data/models/track_model.dart';
import 'score_calculator.dart';

class RoundTrackRecord {
  const RoundTrackRecord({
    required this.track,
    required this.isCorrect,
    required this.pointsEarned,
  });

  final TrackModel track;
  final bool isCorrect;
  final int pointsEarned;
}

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
  final List<RoundTrackRecord> history = [];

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
    TrackModel? track,
  }) {
    answeredCount++;
    if (!isCorrect) {
      currentStreak = 0;
      lastBreakdown = null;
      if (isSurvival && livesRemaining > 0) livesRemaining--;
      if (track != null) {
        history.add(RoundTrackRecord(track: track, isCorrect: false, pointsEarned: 0));
      }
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
    final pts = lastBreakdown!.totalPoints;
    score += pts;
    if (track != null) {
      history.add(RoundTrackRecord(track: track, isCorrect: true, pointsEarned: pts));
    }
    return enteredMania;
  }

  bool recordYearAnswer({
    required int deltaYears,
    required int extensionsUsed,
    required TrackModel track,
  }) {
    answeredCount++;
    final basePts = switch (deltaYears) {
      0 => 200,
      <= 2 => 140,
      <= 5 => 75,
      _ => 0,
    };

    if (basePts <= 0) {
      currentStreak = 0;
      lastBreakdown = null;
      history.add(RoundTrackRecord(track: track, isCorrect: false, pointsEarned: 0));
      return false;
    }

    correctCount++;
    currentStreak++;
    if (currentStreak > bestStreak) bestStreak = currentStreak;
    final enteredMania = currentStreak == ScoreCalculator.maniaStreakThreshold;
    if (enteredMania) maniaActivations++;

    final factor = (1.0 - extensionsUsed * 0.2).clamp(0.4, 1.0);
    final maniaMult = isManiaActive ? 2 : 1;
    final total = (basePts * factor).round() * maniaMult;

    lastBreakdown = ScoreBreakdown(
      totalPoints: total,
      basePoints: basePts,
      speedBonus: 0,
      maniaMultiplier: maniaMult,
    );
    score += total;
    history.add(RoundTrackRecord(track: track, isCorrect: true, pointsEarned: total));
    return enteredMania;
  }
}
