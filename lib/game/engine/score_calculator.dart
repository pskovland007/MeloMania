import '../../data/models/quiz_mode.dart';

class ScoreBreakdown {
  const ScoreBreakdown({
    required this.totalPoints,
    required this.basePoints,
    required this.speedBonus,
    required this.maniaMultiplier,
  });

  final int totalPoints;
  final int basePoints;
  final int speedBonus;
  final int maniaMultiplier;
}

class MelomanRank {
  const MelomanRank({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
  });

  final String title;
  final String subtitle;
  final String badgeLabel;
}

class ScoreCalculator {
  ScoreCalculator._();

  static const int baseScore = 100;
  static const int maxSpeedBonus = 60;
  static const int maniaStreakThreshold = 3;

  static ScoreBreakdown calculate({
    required QuizMode mode,
    required int responseTimeMs,
    required bool usedReplay,
    required int extensionsUsed,
    required bool isManiaActive,
  }) {
    final extensionFactor = (1.0 - extensionsUsed * 0.25).clamp(0.30, 1.0);
    final replayFactor = usedReplay ? 0.85 : 1.0;
    final base = (baseScore * extensionFactor * replayFactor).round();

    final clampedMs = responseTimeMs.clamp(0, 10000);
    var speedRatio = 1.0 - ((clampedMs - 1200).clamp(0, 8800) / 8800.0);
    if (usedReplay || extensionsUsed > 0) speedRatio *= 0.45;
    final speedBonus = (maxSpeedBonus * speedRatio).round();

    final scaled = ((base + speedBonus) * mode.difficultyMultiplier).round();
    final maniaMultiplier = isManiaActive ? 2 : 1;

    return ScoreBreakdown(
      totalPoints: scaled * maniaMultiplier,
      basePoints: base,
      speedBonus: speedBonus,
      maniaMultiplier: maniaMultiplier,
    );
  }

  static int potentialBlitzPoints(int elapsedMs) {
    final clamped = elapsedMs.clamp(0, 25000);
    final ratio = 1.0 - (clamped / 25000.0);
    return (60 + 160 * ratio).round();
  }

  static ScoreBreakdown calculateBlitz({
    required int elapsedMs,
    required bool isManiaActive,
  }) {
    final pts = potentialBlitzPoints(elapsedMs);
    final maniaMultiplier = isManiaActive ? 2 : 1;
    return ScoreBreakdown(
      totalPoints: pts * maniaMultiplier,
      basePoints: 60,
      speedBonus: pts - 60,
      maniaMultiplier: maniaMultiplier,
    );
  }

  static MelomanRank rankForAccuracy(double accuracyPercent) {
    if (accuracyPercent >= 90) {
      return const MelomanRank(
        title: 'Абсолютный МелоМаньяк',
        subtitle: 'Узнаёшь треки быстрее, чем успевает разогреться плеер!',
        badgeLabel: 'S-РАНГ',
      );
    }
    if (accuracyPercent >= 70) {
      return const MelomanRank(
        title: 'Меломан',
        subtitle: 'Отличный слух и мощная музыкальная память.',
        badgeLabel: 'A-РАНГ',
      );
    }
    if (accuracyPercent >= 40) {
      return const MelomanRank(
        title: 'В теме',
        subtitle: 'Хорошее начало — ещё пара раундов, и возьмёшь МАНИЮ!',
        badgeLabel: 'B-РАНГ',
      );
    }
    return const MelomanRank(
      title: 'Случайный прохожий',
      subtitle: 'Попробуй режим 5 сек или Припев, чтобы размяться.',
      badgeLabel: 'C-РАНГ',
    );
  }
}
