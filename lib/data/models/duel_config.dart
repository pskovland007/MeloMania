import 'match_config.dart';
import 'playlist_model.dart';
import 'quiz_mode.dart';

enum DuelThemeSource {
  selected,
  draft5to1,
  randomTheme,
  roulette;

  String get title => switch (this) {
        DuelThemeSource.selected => 'Выбранная',
        DuelThemeSource.draft5to1 => 'Отсев 5 → 1',
        DuelThemeSource.randomTheme => 'Случайная',
        DuelThemeSource.roulette => 'Рулетка',
      };
}

enum DuelInputMode {
  singleDevice,
  wifiBuzzers,
  wifiArena;

  String get title => switch (this) {
        DuelInputMode.singleDevice => 'Один экран',
        DuelInputMode.wifiBuzzers => 'Кнопки Wi-Fi',
        DuelInputMode.wifiArena => 'Квиз-арена',
      };
}

class DuelConfig {
  const DuelConfig({
    this.playlist,
    required this.themeSource,
    required this.isBlitz,
    required this.clipMode,
    required this.endCondition,
    required this.trackLimit,
    required this.timeLimitSeconds,
    required this.answerStyle,
    this.startFromChorus = false,
    this.inputMode = DuelInputMode.singleDevice,
    this.player1Name = 'Красная',
    this.player2Name = 'Синяя',
  });

  final PlaylistModel? playlist;
  final DuelThemeSource themeSource;
  final bool isBlitz;
  final QuizMode clipMode;
  final MatchEndCondition endCondition;
  final int trackLimit;
  final int timeLimitSeconds;
  final AnswerStyle answerStyle;
  final bool startFromChorus;
  final DuelInputMode inputMode;
  final String player1Name;
  final String player2Name;

  bool get effectiveStartFromChorus => startFromChorus || clipMode.isFlash;
  bool get isTimed => isBlitz || endCondition == MatchEndCondition.byTime;
  bool get isRoulette => themeSource == DuelThemeSource.roulette;
  bool get isWifiMode =>
      inputMode == DuelInputMode.wifiBuzzers || inputMode == DuelInputMode.wifiArena;
  bool get isArenaMode => inputMode == DuelInputMode.wifiArena;

  DuelConfig copyWith({
    PlaylistModel? playlist,
    DuelThemeSource? themeSource,
    DuelInputMode? inputMode,
    bool? startFromChorus,
  }) {
    return DuelConfig(
      playlist: playlist ?? this.playlist,
      themeSource: themeSource ?? this.themeSource,
      isBlitz: isBlitz,
      clipMode: clipMode,
      endCondition: endCondition,
      trackLimit: trackLimit,
      timeLimitSeconds: timeLimitSeconds,
      answerStyle: answerStyle,
      startFromChorus: startFromChorus ?? this.startFromChorus,
      inputMode: inputMode ?? this.inputMode,
      player1Name: player1Name,
      player2Name: player2Name,
    );
  }

  MatchConfig toTrackQueueConfig() {
    return MatchConfig(
      playlist: playlist,
      format: isRoulette
          ? GameFormat.roulette
          : (isBlitz ? GameFormat.blitz : GameFormat.classic),
      clipMode: clipMode,
      endCondition: endCondition,
      trackLimit: trackLimit,
      timeLimitSeconds: timeLimitSeconds,
      answerStyle: answerStyle,
      startFromChorus: effectiveStartFromChorus,
      isRandomTheme: themeSource == DuelThemeSource.randomTheme && playlist == null,
    );
  }

  String get rulesBadge {
    final parts = <String>[
      if (isArenaMode) 'Квиз-арена' else if (isWifiMode) 'Wi-Fi 2–6',
      isBlitz ? 'Блиц' : 'Дуэль',
      if (effectiveStartFromChorus) 'Припев',
      if (isRoulette) 'Рулетка',
      if (isTimed) '${timeLimitSeconds ~/ 60} мин' else '$trackLimit треков',
      answerStyle.title,
    ];
    return parts.join(' • ');
  }
}
