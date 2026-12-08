import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final String iconName;
  final bool unlocked;
}

class StatsStore extends ChangeNotifier {
  StatsStore._();
  static final StatsStore instance = StatsStore._();

  SharedPreferences? _prefs;
  bool _initialized = false;

  int totalGames = 0;
  int totalAnswered = 0;
  int totalCorrect = 0;
  int bestStreak = 0;
  int bestClassicScore = 0;
  int bestBlitzScore = 0;
  int bestSurvivalCorrect = 0;
  int totalManiaCount = 0;
  int totalDuelsPlayed = 0;
  int totalDuelSteals = 0;
  int sniper1sCorrect = 0;
  int mistakesCleared = 0;
  int sRanksEarned = 0;

  double get accuracyPercent =>
      totalAnswered == 0 ? 0.0 : (totalCorrect / totalAnswered) * 100.0;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _prefs = await SharedPreferences.getInstance();
    totalGames = _prefs?.getInt('st_games') ?? 0;
    totalAnswered = _prefs?.getInt('st_answered') ?? 0;
    totalCorrect = _prefs?.getInt('st_correct') ?? 0;
    bestStreak = _prefs?.getInt('st_best_streak') ?? 0;
    bestClassicScore = _prefs?.getInt('st_best_classic') ?? 0;
    bestBlitzScore = _prefs?.getInt('st_best_blitz') ?? 0;
    bestSurvivalCorrect = _prefs?.getInt('st_best_survival') ?? 0;
    totalManiaCount = _prefs?.getInt('st_mania') ?? 0;
    totalDuelsPlayed = _prefs?.getInt('st_duels') ?? 0;
    totalDuelSteals = _prefs?.getInt('st_steals') ?? 0;
    sniper1sCorrect = _prefs?.getInt('st_sniper1s') ?? 0;
    mistakesCleared = _prefs?.getInt('st_mistakes_cleared') ?? 0;
    sRanksEarned = _prefs?.getInt('st_sranks') ?? 0;
    notifyListeners();
  }

  Future<void> recordSoloAnswer({
    required bool isCorrect,
    required QuizMode mode,
    required int currentStreak,
    required bool enteredMania,
    required bool clearedMistake,
  }) async {
    await init();
    totalAnswered++;
    if (isCorrect) {
      totalCorrect++;
      if (currentStreak > bestStreak) bestStreak = currentStreak;
      if (enteredMania) totalManiaCount++;
      if (mode == QuizMode.intro1s) sniper1sCorrect++;
      if (clearedMistake) mistakesCleared++;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> recordSoloMatchFinished({
    required MatchConfig config,
    required int score,
    required int correctCount,
    required int answeredCount,
  }) async {
    if (answeredCount <= 0) return;
    await init();
    totalGames++;
    if (config.format == GameFormat.blitz) {
      if (score > bestBlitzScore) bestBlitzScore = score;
    } else if (config.format == GameFormat.survival) {
      if (correctCount > bestSurvivalCorrect) bestSurvivalCorrect = correctCount;
    } else {
      if (score > bestClassicScore) bestClassicScore = score;
    }
    if (answeredCount >= 5 && (correctCount / answeredCount) >= 0.9) {
      sRanksEarned++;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> recordDuelFinished({
    required int totalSteals,
    required int maxStreak,
  }) async {
    await init();
    totalDuelsPlayed++;
    totalDuelSteals += totalSteals;
    if (maxStreak > bestStreak) bestStreak = maxStreak;
    await _persist();
    notifyListeners();
  }

  Future<void> resetAll() async {
    await init();
    totalGames = 0;
    totalAnswered = 0;
    totalCorrect = 0;
    bestStreak = 0;
    bestClassicScore = 0;
    bestBlitzScore = 0;
    bestSurvivalCorrect = 0;
    totalManiaCount = 0;
    totalDuelsPlayed = 0;
    totalDuelSteals = 0;
    sniper1sCorrect = 0;
    mistakesCleared = 0;
    sRanksEarned = 0;
    await _persist();
    notifyListeners();
  }

  List<AchievementDef> get achievements => [
        AchievementDef(
          id: 'first_blood',
          title: 'Первый шаг',
          description: 'Сыграть первый раунд в MeloMania',
          iconName: 'play',
          unlocked: totalGames >= 1 || totalDuelsPlayed >= 1,
        ),
        AchievementDef(
          id: 'sniper_1s',
          title: 'Снайпер 1 секунды',
          description: 'Угадать 10 треков в режиме «1 сек»',
          iconName: 'target',
          unlocked: sniper1sCorrect >= 10,
        ),
        AchievementDef(
          id: 'mania_master',
          title: 'Повелитель МАНИИ',
          description: 'Активировать комбо «МАНИЯ ×2» 5 раз',
          iconName: 'bolt',
          unlocked: totalManiaCount >= 5,
        ),
        AchievementDef(
          id: 'streak_10',
          title: 'На волне',
          description: 'Собрать серию из 10 верных ответов подряд',
          iconName: 'fire',
          unlocked: bestStreak >= 10,
        ),
        AchievementDef(
          id: 's_rank',
          title: 'Абсолютный МелоМаньяк',
          description: 'Получить S-ранг (≥ 90% точности)',
          iconName: 'trophy',
          unlocked: sRanksEarned >= 1,
        ),
        AchievementDef(
          id: 'blitz_2000',
          title: 'Молниеносный Блиц',
          description: 'Набрать 2000+ очков за один Блиц-матч',
          iconName: 'timer',
          unlocked: bestBlitzScore >= 2000,
        ),
        AchievementDef(
          id: 'survivor_15',
          title: 'Выживший',
          description: 'Угадать 15 треков в одном забеге «Выживания»',
          iconName: 'heart',
          unlocked: bestSurvivalCorrect >= 15,
        ),
        AchievementDef(
          id: 'duel_stealer',
          title: 'Мастер перехвата',
          description: 'Сделать 5 перехватов в дуэлях MeloDuel',
          iconName: 'duel',
          unlocked: totalDuelSteals >= 5,
        ),
        AchievementDef(
          id: 'errors_fixed',
          title: 'Работа над ошибками',
          description: 'Исправить 5 ранее неугаданных треков',
          iconName: 'check',
          unlocked: mistakesCleared >= 5,
        ),
        AchievementDef(
          id: 'century',
          title: 'Сотня хитов',
          description: 'Угадать 100 песен за всё время',
          iconName: 'star',
          unlocked: totalCorrect >= 100,
        ),
      ];

  Future<void> _persist() async {
    await _prefs?.setInt('st_games', totalGames);
    await _prefs?.setInt('st_answered', totalAnswered);
    await _prefs?.setInt('st_correct', totalCorrect);
    await _prefs?.setInt('st_best_streak', bestStreak);
    await _prefs?.setInt('st_best_classic', bestClassicScore);
    await _prefs?.setInt('st_best_blitz', bestBlitzScore);
    await _prefs?.setInt('st_best_survival', bestSurvivalCorrect);
    await _prefs?.setInt('st_mania', totalManiaCount);
    await _prefs?.setInt('st_duels', totalDuelsPlayed);
    await _prefs?.setInt('st_steals', totalDuelSteals);
    await _prefs?.setInt('st_sniper1s', sniper1sCorrect);
    await _prefs?.setInt('st_mistakes_cleared', mistakesCleared);
    await _prefs?.setInt('st_sranks', sRanksEarned);
  }
}
