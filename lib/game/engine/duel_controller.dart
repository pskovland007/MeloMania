import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/mistakes_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/stats_store.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/duel_state.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_question.dart';
import '../../data/providers/provider_registry.dart';
import '../audio/clip_player.dart';
import '../audio/sfx_player.dart';
import '../audio/silence_skipper.dart';
import '../audio/track_preloader.dart';
import 'match_timer.dart';
import 'options_generator.dart';
import 'score_calculator.dart';
import 'session_history.dart';
import 'track_queue.dart';

class DuelController extends ChangeNotifier {
  DuelController({
    required this.config,
    required this.settings,
    required this.registry,
  })  : _queue = TrackQueue(
          config: config.toTrackQueueConfig(),
          registry: registry,
        ),
        _clipPlayer = ClipPlayer(),
        _sfxPlayer = SfxPlayer(settings),
        _preloader = TrackPreloader(registry),
        _silenceSkipper = SilenceSkipper(),
        _optionsGenerator = OptionsGenerator(),
        p1 = DuelPlayerStats(id: DuelPlayerId.p1, name: config.player1Name),
        p2 = DuelPlayerStats(id: DuelPlayerId.p2, name: config.player2Name) {
    if (config.isTimed) {
      _matchTimer = MatchTimer(
        totalSeconds: config.timeLimitSeconds,
        onTick: (sec) {
          if (!_disposed && sec > 0 && sec <= 10) _sfxPlayer.play(SfxType.tick);
          notifyListeners();
        },
        onExpired: _onMatchExpired,
      );
    }
  }

  static const int _maxTrackMs = 35000;
  static const int _falseStartFreezeMs = 1500;
  static const int _errorPenalty = 50;

  final DuelConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;
  final DuelPlayerStats p1;
  final DuelPlayerStats p2;

  final ValueNotifier<int> trackElapsedNotifier = ValueNotifier<int>(0);
  final ValueNotifier<double> answerProgressNotifier = ValueNotifier<double>(1.0);

  final TrackQueue _queue;
  final ClipPlayer _clipPlayer;
  final SfxPlayer _sfxPlayer;
  final TrackPreloader _preloader;
  final SilenceSkipper _silenceSkipper;
  final OptionsGenerator _optionsGenerator;
  MatchTimer? _matchTimer;

  DuelPhase phase = DuelPhase.loadingPool;
  QuizQuestion? currentQuestion;
  DuelPlayerId? activeResponder;
  DuelOutcomeBanner? lastOutcome;
  int? lastChosenIndex;
  String? errorMessage;

  int completedRounds = 0;
  int countdownValue = 3;
  int answerRemainingMs = 0;
  int _lastAnswerTickSec = 99;
  bool verbalAnswerShown = false;
  bool isPaused = false;
  bool _matchRecorded = false;
  bool _resolvingAttempt = false;
  bool _advancingRound = false;

  String? _currentTrackUrl;
  Timer? _countdownTimer;
  Timer? _answerTimer;
  Timer? _freezeTicker;
  Timer? _nextRoundTimer;
  bool _disposed = false;

  int get trackElapsedMs => trackElapsedNotifier.value;
  DuelPlayerStats statsOf(DuelPlayerId id) => id == DuelPlayerId.p1 ? p1 : p2;
  DuelPlayerStats opponentOf(DuelPlayerId id) => id == DuelPlayerId.p1 ? p2 : p1;
  String get resolvedTitle => _queue.resolvedTitle;
  String? get timerLabel => _matchTimer?.formatted;
  bool get isAudioPlaying => phase == DuelPhase.listening && !isPaused;
  double get answerProgress => answerProgressNotifier.value;

  Future<void> start() async {
    _setPhase(DuelPhase.loadingPool);
    final ok = await _queue.loadInitial();
    if (_disposed) return;
    if (!ok) {
      errorMessage = 'В выбранной теме недостаточно треков (нужно минимум 4).';
      _setPhase(DuelPhase.error);
      return;
    }
    await _prepareNextRound();
  }

  void buzz(DuelPlayerId playerId) {
    if (_disposed || isPaused || _resolvingAttempt) return;
    final player = statsOf(playerId);

    if (phase == DuelPhase.countdown) {
      if (!player.isFrozenNow) {
        player.falseStartUntil =
            DateTime.now().add(const Duration(milliseconds: _falseStartFreezeMs));
        if (Platform.isAndroid) HapticFeedback.vibrate();
        _sfxPlayer.play(SfxType.wrong);
        _startFreezeTicker();
        notifyListeners();
      }
      return;
    }

    if (phase != DuelPhase.listening) return;
    if (player.lockedOutForTrack || player.isFrozenNow) return;

    activeResponder = playerId;
    verbalAnswerShown = false;
    unawaited(_clipPlayer.pause());
    if (Platform.isAndroid) HapticFeedback.mediumImpact();
    _sfxPlayer.play(SfxType.buzzer);

    if (config.answerStyle == AnswerStyle.verbal) {
      _setPhase(DuelPhase.verbalCheck);
      return;
    }

    answerRemainingMs = settings.duelAnswerSeconds * 1000;
    answerProgressNotifier.value = 1.0;
    _lastAnswerTickSec = settings.duelAnswerSeconds + 1;
    _setPhase(DuelPhase.answering);
    _startAnswerCountdown();
  }

  void showVerbalAnswer() {
    if (phase != DuelPhase.verbalCheck) return;
    verbalAnswerShown = true;
    notifyListeners();
  }

  void submitVerbalJudgment(bool guessed) {
    if (phase != DuelPhase.verbalCheck || activeResponder == null || _resolvingAttempt) return;
    _resolvePlayerAttempt(activeResponder!, isCorrect: guessed, chosenIndex: null);
  }

  void submitOption(DuelPlayerId playerId, int optionIndex) {
    if (phase != DuelPhase.answering || activeResponder != playerId || _resolvingAttempt) return;
    final q = currentQuestion;
    if (q == null) return;
    _cancelAnswerTimer();
    _resolvePlayerAttempt(
      playerId,
      isCorrect: optionIndex == q.correctIndex,
      chosenIndex: optionIndex,
    );
  }

  void togglePause() {
    if (phase != DuelPhase.listening && phase != DuelPhase.countdown) return;
    isPaused = !isPaused;
    if (isPaused) {
      unawaited(_clipPlayer.pause());
      _matchTimer?.pause();
      _countdownTimer?.cancel();
    } else if (phase == DuelPhase.countdown) {
      _runCountdown();
    } else if (phase == DuelPhase.listening) {
      _matchTimer?.startOrResume();
      _resumeTrackListening();
    }
    notifyListeners();
  }

  void nextRoundNow() {
    if (phase != DuelPhase.revealed || _advancingRound) return;
    _nextRoundTimer?.cancel();
    _advanceOrFinish();
  }

  void finishEarly() {
    _cancelAllTimers();
    _matchTimer?.pause();
    unawaited(_clipPlayer.stop());
    _finishDuel();
  }

  void _finishDuel() {
    if (!_matchRecorded && completedRounds > 0) {
      _matchRecorded = true;
      unawaited(StatsStore.instance.recordDuelFinished(
        totalSteals: p1.stealsCount + p2.stealsCount,
        maxStreak: max(p1.bestStreak, p2.bestStreak),
      ));
    }
    _setPhase(DuelPhase.finished);
  }

  void _resolvePlayerAttempt(
    DuelPlayerId playerId, {
    required bool isCorrect,
    int? chosenIndex,
  }) {
    if (_resolvingAttempt) return;
    _resolvingAttempt = true;
    final player = statsOf(playerId);
    final opponent = opponentOf(playerId);
    lastChosenIndex = chosenIndex;

    if (isCorrect) {
      final pts = ScoreCalculator.potentialBlitzPoints(trackElapsedMs);
      player.score += pts;
      player.correctCount++;
      player.streak++;
      if (player.streak > player.bestStreak) player.bestStreak = player.streak;
      if (opponent.lockedOutForTrack) player.stealsCount++;

      opponent.streak = 0;
      if (Platform.isAndroid) {
        player.streak >= 3 ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
      }
      _sfxPlayer.play(player.streak >= 3 ? SfxType.combo : SfxType.correct);
      lastOutcome = DuelOutcomeBanner(
        winner: playerId,
        pointsDelta: pts,
        message: opponent.lockedOutForTrack
            ? '${player.name} перехватил! +$pts'
            : '${player.name} угадал! +$pts',
      );
      _revealRound();
      return;
    }

    player.wrongCount++;
    player.streak = 0;
    player.lockedOutForTrack = true;
    if (settings.duelErrorPenalty) {
      player.score = (player.score - _errorPenalty).clamp(0, 999999);
    }
    if (Platform.isAndroid) HapticFeedback.vibrate();
    _sfxPlayer.play(SfxType.wrong);
    activeResponder = null;

    if (opponent.lockedOutForTrack) {
      final q = currentQuestion;
      if (q != null) unawaited(MistakesStore.instance.addMistake(q.targetTrack));
      lastOutcome = const DuelOutcomeBanner(
        winner: null,
        pointsDelta: 0,
        message: 'Никто не угадал этот трек',
      );
      _revealRound();
      return;
    }

    _resolvingAttempt = false;
    _setPhase(DuelPhase.listening);
    _resumeTrackListening();
  }

  void _revealRound() {
    _cancelAnswerTimer();
    _matchTimer?.pause();
    completedRounds++;
    _setPhase(DuelPhase.revealed);

    final q = currentQuestion;
    if (q != null && !config.isBlitz) {
      final previewMs = _silenceSkipper.computeRevealPreviewMs(q.targetTrack, config.clipMode);
      _clipPlayer.playRevealPreview(previewStartMs: previewMs, volume: settings.musicVolume);
    }

    _nextRoundTimer?.cancel();
    _nextRoundTimer = Timer(Duration(milliseconds: config.isBlitz ? 1700 : 2800), () {
      if (!_disposed && phase == DuelPhase.revealed) _advanceOrFinish();
    });
  }

  Future<void> _advanceOrFinish() async {
    if (_advancingRound || _disposed) return;
    _advancingRound = true;
    await _clipPlayer.pause();
    if (_disposed) return;
    final done = (_matchTimer?.isExpired ?? false) ||
        (!config.isTimed && config.trackLimit > 0 && completedRounds >= config.trackLimit);
    if (done) {
      _finishDuel();
      return;
    }
    await _prepareNextRound();
  }

  Future<void> _prepareNextRound() async {
    _cancelAllTimers();
    _resolvingAttempt = false;
    p1.resetRoundFlags();
    p2.resetRoundFlags();
    activeResponder = null;
    lastOutcome = null;
    lastChosenIndex = null;
    verbalAnswerShown = false;
    trackElapsedNotifier.value = 0;
    answerProgressNotifier.value = 1.0;
    _setPhase(DuelPhase.loadingTrack);

    for (var fail = 0; fail < 8 && !_disposed; fail++) {
      final target = await _queue.next();
      if (_disposed || target == null) break;
      for (final next in _queue.upcoming.take(2)) {
        _preloader.preload(next);
      }

      final url = await _preloader.getOrResolve(target);
      if (_disposed) return;
      if (url == null || url.isEmpty) {
        _preloader.invalidate(target);
        AppLogger.instance.warn('DUEL', 'Автопропуск "${target.title}": нет ссылки');
        continue;
      }

      _currentTrackUrl = url;
      currentQuestion = _optionsGenerator.buildQuestion(
        target: target,
        pool: _queue.pool,
        roundIndex: completedRounds,
        totalRounds: config.isTimed ? 0 : config.trackLimit,
        answerStyle: config.answerStyle,
      );

      _advancingRound = false;
      countdownValue = 3;
      _setPhase(DuelPhase.countdown);
      _sfxPlayer.play(SfxType.tick);
      _runCountdown();
      return;
    }

    _advancingRound = false;
    if (!_disposed) {
      errorMessage = 'Не удалось загрузить треки для дуэли. Проверьте сеть или логи.';
      _setPhase(DuelPhase.error);
    }
  }

  void _runCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (_disposed || isPaused || phase != DuelPhase.countdown) {
        timer.cancel();
        return;
      }
      countdownValue--;
      if (countdownValue <= 0) {
        timer.cancel();
        _beginTrackListening();
      } else {
        _sfxPlayer.play(SfxType.tick);
        notifyListeners();
      }
    });
  }

  Future<void> _beginTrackListening() async {
    final q = currentQuestion;
    final url = _currentTrackUrl;
    if (q == null || url == null || _disposed) return;

    final startMs = config.clipMode.isFlash
        ? _silenceSkipper.computeStartMs(
            q.targetTrack,
            config.clipMode,
            skipIntroSilence: settings.skipIntroSilence,
            startFromChorus: true,
          )
        : _silenceSkipper.computeBlitzStartMs(
            q.targetTrack,
            skipIntroSilence: settings.skipIntroSilence,
            startFromChorus: config.effectiveStartFromChorus,
          );

    _setPhase(DuelPhase.listening);
    final ok = await _clipPlayer.playContinuous(
      url: url,
      startMs: startMs,
      maxDurationMs: _maxTrackMs,
      volume: settings.musicVolume,
      onElapsed: (ms) {
        if (_disposed || phase != DuelPhase.listening) return;
        trackElapsedNotifier.value = ms;
      },
      onEnded: _onTrackTimeUp,
    );
    if (_disposed) return;
    if (!ok) {
      _preloader.invalidate(q.targetTrack);
      await _prepareNextRound();
      return;
    }
    SessionHistory.instance.markPlayed(q.targetTrack);
    _matchTimer?.startOrResume();
  }

  void _resumeTrackListening() {
    final remaining = _maxTrackMs - trackElapsedMs;
    _clipPlayer.resumeContinuous(
      remainingMs: remaining,
      baseElapsedMs: trackElapsedMs,
      volume: settings.musicVolume,
      onElapsed: (ms) {
        if (_disposed || phase != DuelPhase.listening) return;
        trackElapsedNotifier.value = ms;
      },
      onEnded: _onTrackTimeUp,
    );
  }

  void _onTrackTimeUp() {
    if (_disposed || phase != DuelPhase.listening) return;
    final q = currentQuestion;
    if (q != null) unawaited(MistakesStore.instance.addMistake(q.targetTrack));
    lastOutcome = const DuelOutcomeBanner(
      winner: null,
      pointsDelta: 0,
      message: 'Время трека истекло',
    );
    _revealRound();
  }

  void _startAnswerCountdown() {
    _cancelAnswerTimer();
    final totalMs = settings.duelAnswerSeconds * 1000;
    _answerTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_disposed || phase != DuelPhase.answering || activeResponder == null) {
        timer.cancel();
        return;
      }
      answerRemainingMs -= 100;
      answerProgressNotifier.value =
          totalMs <= 0 ? 0.0 : (answerRemainingMs / totalMs).clamp(0.0, 1.0);
      final secLeft = (answerRemainingMs / 1000.0).ceil();
      if (secLeft > 0 && secLeft <= 3 && secLeft < _lastAnswerTickSec) {
        _lastAnswerTickSec = secLeft;
        _sfxPlayer.play(SfxType.tick);
      }
      if (answerRemainingMs <= 0) {
        answerRemainingMs = 0;
        answerProgressNotifier.value = 0.0;
        timer.cancel();
        _resolvePlayerAttempt(activeResponder!, isCorrect: false, chosenIndex: null);
      }
    });
  }

  void _startFreezeTicker() {
    _freezeTicker?.cancel();
    _freezeTicker = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      notifyListeners();
      if (!p1.isFrozenNow && !p2.isFrozenNow) timer.cancel();
    });
  }

  void _onMatchExpired() {
    if (_disposed || phase == DuelPhase.finished) return;
    _cancelAllTimers();
    unawaited(_clipPlayer.stop());
    _finishDuel();
  }

  void _cancelAnswerTimer() {
    _answerTimer?.cancel();
    _answerTimer = null;
  }

  void _cancelAllTimers() {
    _countdownTimer?.cancel();
    _answerTimer?.cancel();
    _freezeTicker?.cancel();
    _nextRoundTimer?.cancel();
  }

  void _setPhase(DuelPhase next) {
    if (_disposed) return;
    phase = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelAllTimers();
    _matchTimer?.dispose();
    _preloader.clear();
    trackElapsedNotifier.dispose();
    answerProgressNotifier.dispose();
    unawaited(_clipPlayer.dispose());
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }
}
