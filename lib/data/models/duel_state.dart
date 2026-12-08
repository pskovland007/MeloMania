enum DuelPlayerId { p1, p2 }

enum DuelPhase {
  loadingPool,
  loadingTrack,
  countdown,
  listening,
  answering,
  verbalCheck,
  revealed,
  finished,
  error,
}

class DuelPlayerStats {
  DuelPlayerStats({required this.id, required this.name});

  final DuelPlayerId id;
  final String name;
  int score = 0;
  int correctCount = 0;
  int wrongCount = 0;
  int stealsCount = 0;
  int streak = 0;
  int bestStreak = 0;

  bool lockedOutForTrack = false;
  DateTime? falseStartUntil;

  bool get isFrozenNow =>
      falseStartUntil != null && DateTime.now().isBefore(falseStartUntil!);

  int get freezeRemainingMs {
    if (falseStartUntil == null) return 0;
    final diff = falseStartUntil!.difference(DateTime.now()).inMilliseconds;
    return diff > 0 ? diff : 0;
  }

  void resetRoundFlags() {
    lockedOutForTrack = false;
    falseStartUntil = null;
  }
}

class DuelOutcomeBanner {
  const DuelOutcomeBanner({
    required this.winner,
    required this.pointsDelta,
    required this.message,
  });

  final DuelPlayerId? winner;
  final int pointsDelta;
  final String message;
}
