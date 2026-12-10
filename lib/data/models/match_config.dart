import 'playlist_model.dart';
import 'quiz_mode.dart';

enum GameFormat {
  classic,
  blitz,
  survival,
  roulette,
  guessYear;

  String get title => switch (this) {
        GameFormat.classic => 'Классика',
        GameFormat.blitz => 'Блиц',
        GameFormat.survival => 'Выживание',
        GameFormat.roulette => 'Рулетка',
        GameFormat.guessYear => 'Угадай год',
      };

  String get description => switch (this) {
        GameFormat.classic => 'Отрывки 1–5 сек, Припев или Флэш',
        GameFormat.blitz => 'Трек играет непрерывно — жми быстрее!',
        GameFormat.survival => '3 жизни, ускорение 5с → 3с → 1с',
        GameFormat.roulette => 'Случайный микс из разных жанров',
        GameFormat.guessYear => 'Определи год релиза на шкале времени',
      };
}

enum MatchEndCondition {
  byTracks,
  byTime;

  String get title => switch (this) {
        MatchEndCondition.byTracks => 'По трекам',
        MatchEndCondition.byTime => 'На время',
      };
}

enum AnswerStyle {
  fourOptions,
  verbal,
  artistOnly;

  String get title => switch (this) {
        AnswerStyle.fourOptions => '4 варианта',
        AnswerStyle.verbal => 'Вслух',
        AnswerStyle.artistOnly => 'Только артист',
      };
}

class MatchConfig {
  const MatchConfig({
    this.playlist,
    required this.format,
    required this.clipMode,
    required this.endCondition,
    required this.trackLimit,
    required this.timeLimitSeconds,
    required this.answerStyle,
    this.startFromChorus = false,
    this.isRandomTheme = false,
    this.isMistakesMode = false,
    this.isRouletteSource = false,
  });

  final PlaylistModel? playlist;
  final GameFormat format;
  final QuizMode clipMode;
  final MatchEndCondition endCondition;
  final int trackLimit; // 0 = бесконечно
  final int timeLimitSeconds;
  final AnswerStyle answerStyle;
  final bool startFromChorus;
  final bool isRandomTheme;
  final bool isMistakesMode;
  final bool isRouletteSource;

  bool get effectiveStartFromChorus => startFromChorus || clipMode.isFlash;

  bool get usesRoulettePool => format == GameFormat.roulette || isRouletteSource;

  bool get isTimed =>
      format == GameFormat.blitz || endCondition == MatchEndCondition.byTime;

  bool get isInfiniteTracks =>
      !isTimed && (format == GameFormat.survival || trackLimit <= 0);

  String get headerTitle {
    if (isMistakesMode) return 'Работа над ошибками';
    if (usesRoulettePool) return 'Жанровая рулетка';
    return playlist?.title ?? 'Случайная тема';
  }

  String get rulesBadge {
    if (isMistakesMode) {
      return 'Работа над ошибками • ${clipMode.title}${effectiveStartFromChorus ? ' • Припев' : ''}';
    }
    final parts = <String>[
      if (isRouletteSource && format != GameFormat.roulette) 'Рулетка',
      format.title,
    ];
    if (format != GameFormat.blitz && format != GameFormat.survival) {
      parts.add(clipMode.title);
    }
    if (effectiveStartFromChorus && !clipMode.isChorus) {
      parts.add('Припев');
    }
    if (isTimed) {
      parts.add('${timeLimitSeconds ~/ 60} мин');
    } else if (format == GameFormat.survival) {
      parts.add('3 жизни');
    } else {
      parts.add(trackLimit <= 0 ? '∞' : '$trackLimit треков');
    }
    return parts.join(' • ');
  }
}
