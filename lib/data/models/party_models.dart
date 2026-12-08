import 'package:flutter/material.dart';

enum WifiPartyMode {
  buzzers,
  arena;

  String get title => switch (this) {
        WifiPartyMode.buzzers => 'Кнопки по Wi-Fi (2–6 команд)',
        WifiPartyMode.arena => 'Квиз-арена Kahoot (2–6 команд)',
      };
}

enum PartyPhase {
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

class PartyTeam {
  PartyTeam({
    required this.id,
    required this.name,
    required this.emoji,
    required this.colorHex,
    this.connected = true,
  });

  final String id;
  String name;
  String emoji;
  String colorHex;
  bool connected;

  int score = 0;
  int correctCount = 0;
  int wrongCount = 0;
  int streak = 0;
  int bestStreak = 0;

  bool lockedOutForTrack = false;
  DateTime? falseStartUntil;

  // Для режима Квиз-арена (одновременные ответы)
  int? roundAnswerIndex;
  int? roundAnswerMs;
  int roundPointsDelta = 0;
  bool roundAnswerCorrect = false;

  bool get hasAnsweredRound => roundAnswerIndex != null;

  bool get isFrozenNow =>
      falseStartUntil != null && DateTime.now().isBefore(falseStartUntil!);

  int get freezeRemainingMs {
    if (falseStartUntil == null) return 0;
    final diff = falseStartUntil!.difference(DateTime.now()).inMilliseconds;
    return diff > 0 ? diff : 0;
  }

  Color get color {
    final cleaned = colorHex.replaceAll('#', '').trim();
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value != null ? Color(value) : const Color(0xFF38BDF8);
  }

  void resetRoundFlags() {
    lockedOutForTrack = false;
    falseStartUntil = null;
    roundAnswerIndex = null;
    roundAnswerMs = null;
    roundPointsDelta = 0;
    roundAnswerCorrect = false;
  }

  void resetMatchStats() {
    score = 0;
    correctCount = 0;
    wrongCount = 0;
    streak = 0;
    bestStreak = 0;
    resetRoundFlags();
  }

  Map<String, dynamic> toClientJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'color': colorHex,
        'score': score,
        'streak': streak,
        'connected': connected,
        'locked': lockedOutForTrack,
        'freezeMs': freezeRemainingMs,
        'answered': hasAnsweredRound,
        'roundCorrect': roundAnswerCorrect,
        'roundDelta': roundPointsDelta,
      };
}

class PartyPresets {
  PartyPresets._();

  static const int maxTeams = 6;

  static const List<String> colors = [
    '#FF5E73',
    '#38BDF8',
    '#22C55E',
    '#FFB800',
    '#A855F7',
    '#F97316',
  ];

  static const List<String> emojis = [
    '🔥',
    '⚡',
    '🎸',
    '🎧',
    '🦊',
    '🚀',
    '👑',
    '💎',
  ];
}
