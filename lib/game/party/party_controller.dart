import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/mistakes_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/stats_store.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/match_config.dart';
import '../../data/models/party_models.dart';
import '../../data/models/quiz_question.dart';
import '../../data/providers/provider_registry.dart';
import '../audio/clip_player.dart';
import '../audio/sfx_player.dart';
import '../audio/silence_skipper.dart';
import '../audio/track_preloader.dart';
import '../engine/match_timer.dart';
import '../engine/options_generator.dart';
import '../engine/score_calculator.dart';
import '../engine/session_history.dart';
import '../engine/track_queue.dart';
import 'party_wifi_server.dart';

class PartyController extends ChangeNotifier {
  PartyController({
    required this.config,
    required this.server,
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
        _optionsGenerator = OptionsGenerator() {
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
    server
      ..onBuzz = handleBuzz
      ..onAnswer = handleAnswer;
  }

  static const int _buzzTrackMs = 35000;
  static const int _arenaRoundMs = 18000;
  static const int _falseStartFreezeMs = 1500;
  static const int _errorPenalty = 50;
  static const int _wsProgressThrottleMs = 400;

  final DuelConfig config;
  final PartyWifiServer server;
  final SettingsStore settings;
  final ProviderRegistry registry;

  /// Изолированный прогресс для экрана ведущего — не вызывает перерисовку экрана и спам в WebSocket.
  final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0.0);

  final TrackQueue _queue;
  final ClipPlayer _clipPlayer;
  final SfxPlayer _sfxPlayer;
  final TrackPreloader _preloader;
  final SilenceSkipper _silenceSkipper;
  final OptionsGenerator _optionsGenerator;
  MatchTimer? _matchTimer;

  PartyPhase phase = PartyPhase.loadingPool;
  QuizQuestion? currentQuestion;
  String? activeResponderId;
  String outcomeMessage = '';
  String? errorMessage;

  int completedRounds = 0;
  int countdownValue = 3;
  int trackElapsedMs = 0;
  int answerRemainingMs = 0;
  int _lastTickSec = 99;
  bool verbalAnswerShown = false;
  bool isPaused = false;

  String? _currentTrackUrl;
  Timer? _countdownTimer;
  Timer? _answerTimer;
  Timer? _freezeTicker;
  Timer? _nextRoundTimer;
  DateTime _lastProgressBroadcast = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;
  bool _matchRecorded = false;
  bool _resolvingAttempt = false;
  bool _advancingRound = false;

  bool get isArena => config.isArenaMode;
  String get resolvedTitle => _queue.resolvedTitle;
  String? get timerLabel => _matchTimer?.formatted;
  bool get isAudioPlaying => phase == PartyPhase.listening && !isPaused;
  PartyTeam? get activeResponder =>
      activeResponderId == null ? null : server.findTeam(activeResponderId!);

  List<PartyTeam> get sortedLeaderboard {
    final copy = List<PartyTeam>.from(server.teams);
    copy.sort((a, b) => b.score.compareTo(a.score));
    return copy;
  }

  int get arenaAnsweredCount =>
      server.teams.where((t) => t.hasAnsweredRound).length;

  int get arenaExpectedCount {
    final online = server.teams.where((t) => t.connected).length;
    return online > 0 ? online : server.teams.length;
  }

  double get activeProgress => progressNotifier.value;

  double _computeActiveProgress() {
    if (isArena) {
      return (1.0 - (trackElapsedMs / _arenaRoundMs)).clamp(0.0, 1.0);
    }
    if (phase == PartyPhase.answering) {
      final total = settings.duelAnswerSeconds * 1000;
      return total <= 0 ? 0.0 : (answerRemainingMs / total).clamp(0.0, 1.0);
    }
    return (trackElapsedMs / _buzzTrackMs).clamp(0.0, 1.0);
  }

  Future<void> start() async {
    server.resetAllTeamsForRematch();
    _setPhase(PartyPhase.loadingPool);
    final ok = await _queue.loadInitial();
    if (_disposed) return;
    if (!ok) {
      errorMessage = 'В выбранной теме недостаточно треков (нужно минимум 4).';
      _setPhase(PartyPhase.error);
      return;
    }
    await _prepareNextRound();
  }

  void handleBuzz(String teamId) {
    if (_disposed || isPaused || isArena || _resolvingAttempt) return;
    final team = server.findTeam(teamId);
    if (team == null) return;

    if (phase == PartyPhase.countdown) {
      if (!team.isFrozenNow) {
        team.falseStartUntil =
            DateTime.now().add(const Duration(milliseconds: _falseStartFreezeMs));
        _sfxPlayer.play(SfxType.wrong);
        _startFreezeTicker();
        _syncAndNotify();
      }
      return;
    }

    if (phase != PartyPhase.listening) return;
    if (team.lockedOutForTrack || team.isFrozenNow) return;

    activeResponderId = teamId;
    verbalAnswerShown = false;
    unawaited(_clipPlayer.pause());
    _sfxPlayer.play(SfxType.buzzer);

    if (config.answerStyle == AnswerStyle.verbal) {
      _setPhase(PartyPhase.verbalCheck);
      return;
    }

    answerRemainingMs = settings.duelAnswerSeconds * 1000;
    progressNotifier.value = 1.0;
    _lastTickSec = settings.duelAnswerSeconds + 1;
    _setPhase(PartyPhase.answering);
    _startAnswerCountdown();
  }

  void handleAnswer(String teamId, int optionIndex) {
    if (_disposed || isPaused || _resolvingAttempt) return;
    final team = server.findTeam(teamId);
    final q = currentQuestion;
    if (team == null || q == null) return;

    if (isArena) {
      if (phase != PartyPhase.listening || team.hasAnsweredRound) return;
      team.roundAnswerIndex = optionIndex;
      team.roundAnswerMs = trackElapsedMs;
      _sfxPlayer.play(SfxType.tick);

      final allAnswered = server.teams
          .where((t) => t.connected)
          .every((t) => t.hasAnsweredRound);
      if (allAnswered && server.connectedCount > 0) {
        _finalizeArenaRound();
      } else {
        _syncAndNotify();
      }
      return;
    }

    if (phase != PartyPhase.answering || activeResponderId != teamId) return;
    _cancelAnswerTimer();
    _resolveBuzzerAttempt(team, isCorrect: optionIndex == q.correctIndex);
  }

  void showVerbalAnswer() {
    if (phase != PartyPhase.verbalCheck) return;
    verbalAnswerShown = true;
    _syncAndNotify();
  }

  void submitVerbalJudgment(bool guessed) {
    if (phase != PartyPhase.verbalCheck || activeResponder == null || _resolvingAttempt) return;
    _resolveBuzzerAttempt(activeResponder!, isCorrect: guessed);
  }

  void togglePause() {
    if (phase != PartyPhase.listening && phase != PartyPhase.countdown) return;
    isPaused = !isPaused;
    if (isPaused) {
      unawaited(_clipPlayer.pause());
      _matchTimer?.pause();
      _countdownTimer?.cancel();
    } else if (phase == PartyPhase.countdown) {
      _runCountdown();
    } else if (phase == PartyPhase.listening) {
      _matchTimer?.startOrResume();
      _resumeListening();
    }
    _syncAndNotify();
  }

  void nextRoundNow() {
    if (phase != PartyPhase.revealed || _advancingRound) return;
    _nextRoundTimer?.cancel();
    _advanceOrFinish();
  }

  void finishEarly() {
    _cancelAllTimers();
    _matchTimer?.pause();
    unawaited(_clipPlayer.stop());
    _finishMatch();
  }

  void _resolveBuzzerAttempt(PartyTeam team, {required bool isCorrect}) {
    if (_resolvingAttempt) return;
    _resolvingAttempt = true;

    if (isCorrect) {
      final pts = ScoreCalculator.potentialBlitzPoints(trackElapsedMs);
      team.score += pts;
      team.correctCount++;
      team.streak++;
      if (team.streak > team.bestStreak) team.bestStreak = team.streak;
      team.roundAnswerCorrect = true;
      team.roundPointsDelta = pts;

      for (final other in server.teams) {
        if (other.id != team.id) other.streak = 0;
      }

      _sfxPlayer.play(team.streak >= 3 ? SfxType.combo : SfxType.correct);
      outcomeMessage = '${team.emoji} ${team.name} угадал! +$pts';
      _revealRound();
      return;
    }

    team.wrongCount++;
    team.streak = 0;
    team.lockedOutForTrack = true;
    if (settings.duelErrorPenalty) {
      team.score = (team.score - _errorPenalty).clamp(0, 999999);
    }
    _sfxPlayer.play(SfxType.wrong);
    activeResponderId = null;

    final anyRemaining = server.teams.any((t) => t.connected && !t.lockedOutForTrack);
    if (!anyRemaining) {
      final q = currentQuestion;
      if (q != null) unawaited(MistakesStore.instance.addMistake(q.targetTrack));
      outcomeMessage = 'Никто не угадал этот трек';
      _revealRound();
      return;
    }

    _resolvingAttempt = false;
    _setPhase(PartyPhase.listening);
    _resumeListening();
  }

  void _finalizeArenaRound() {
    final q = currentQuestion;
    if (q == null || phase != PartyPhase.listening || _resolvingAttempt) return;
    _resolvingAttempt = true;
    unawaited(_clipPlayer.pause());

    PartyTeam? fastestWinner;
    var correctTeams = 0;

    for (final team in server.teams) {
      if (team.roundAnswerIndex == q.correctIndex) {
        correctTeams++;
        final elapsed = (team.roundAnswerMs ?? _arenaRoundMs).clamp(0, _arenaRoundMs);
        final speedRatio = 1.0 - (elapsed / _arenaRoundMs);
        final base = (100 + 120 * speedRatio).round();
        team.streak++;
        if (team.streak > team.bestStreak) team.bestStreak = team.streak;
        final pts = team.streak >= 3 ? (base * 1.5).round() : base;
        team.score += pts;
        team.correctCount++;
        team.roundAnswerCorrect = true;
        team.roundPointsDelta = pts;
        if (fastestWinner == null ||
            (team.roundAnswerMs ?? 999999) < (fastestWinner.roundAnswerMs ?? 999999)) {
          fastestWinner = team;
        }
      } else {
        if (team.hasAnsweredRound) team.wrongCount++;
        team.streak = 0;
        team.roundAnswerCorrect = false;
        team.roundPointsDelta = 0;
      }
    }

    if (correctTeams == 0) {
      unawaited(MistakesStore.instance.addMistake(q.targetTrack));
      _sfxPlayer.play(SfxType.wrong);
      outcomeMessage = 'Никто не угадал этот трек';
    } else {
      _sfxPlayer.play(correctTeams > 1 ? SfxType.combo : SfxType.correct);
      outcomeMessage = fastestWinner != null
          ? 'Быстрее всех: ${fastestWinner.emoji} ${fastestWinner.name} (+${fastestWinner.roundPointsDelta})'
          : 'Угадали команд: $correctTeams';
    }
    _revealRound();
  }

  void _revealRound() {
    _cancelAnswerTimer();
    _matchTimer?.pause();
    completedRounds++;
    _setPhase(PartyPhase.revealed);

    final q = currentQuestion;
    if (q != null && !config.isBlitz) {
      final previewMs = _silenceSkipper.computeRevealPreviewMs(q.targetTrack, config.clipMode);
      _clipPlayer.playRevealPreview(previewStartMs: previewMs, volume: settings.musicVolume);
    }

    _nextRoundTimer?.cancel();
    _nextRoundTimer = Timer(Duration(milliseconds: isArena ? 3600 : 2800), () {
      if (!_disposed && phase == PartyPhase.revealed) _advanceOrFinish();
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
      _finishMatch();
      return;
    }
    await _prepareNextRound();
  }

  void _finishMatch() {
    if (!_matchRecorded && completedRounds > 0) {
      _matchRecorded = true;
      final topStreak = server.teams.fold<int>(0, (m, t) => max(m, t.bestStreak));
      unawaited(StatsStore.instance.recordDuelFinished(
        totalSteals: 0,
        maxStreak: topStreak,
      ));
    }
    _setPhase(PartyPhase.finished);
  }

  Future<void> _prepareNextRound() async {
    _cancelAllTimers();
    _resolvingAttempt = false;
    for (final t in server.teams) {
      t.resetRoundFlags();
    }
    activeResponderId = null;
    outcomeMessage = '';
    verbalAnswerShown = false;
    trackElapsedMs = 0;
    progressNotifier.value = isArena ? 1.0 : 0.0;
    _lastTickSec = 99;
    _setPhase(PartyPhase.loadingTrack);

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
        AppLogger.instance.warn('PARTY', 'Автопропуск "${target.title}": нет ссылки');
        continue;
      }

      _currentTrackUrl = url;
      currentQuestion = _optionsGenerator.buildQuestion(
        target: target,
        pool: _queue.pool,
        roundIndex: completedRounds,
        totalRounds: config.isTimed ? 0 : config.trackLimit,
        answerStyle: isArena && config.answerStyle == AnswerStyle.verbal
            ? AnswerStyle.fourOptions
            : config.answerStyle,
      );

      _advancingRound = false;
      countdownValue = 3;
      _setPhase(PartyPhase.countdown);
      _sfxPlayer.play(SfxType.tick);
      _runCountdown();
      return;
    }

    _advancingRound = false;
    if (!_disposed) {
      errorMessage = 'Не удалось загрузить треки. Проверьте сеть или логи.';
      _setPhase(PartyPhase.error);
    }
  }

  void _runCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (_disposed || isPaused || phase != PartyPhase.countdown) {
        timer.cancel();
        return;
      }
      countdownValue--;
      if (countdownValue <= 0) {
        timer.cancel();
        _beginListening();
      } else {
        _sfxPlayer.play(SfxType.tick);
        _syncAndNotify();
      }
    });
  }

  Future<void> _beginListening() async {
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

    final maxMs = isArena ? _arenaRoundMs : _buzzTrackMs;
    _lastTickSec = 99;
    progressNotifier.value = _computeActiveProgress();
    _setPhase(PartyPhase.listening);

    final ok = await _clipPlayer.playContinuous(
      url: url,
      startMs: startMs,
      maxDurationMs: maxMs,
      volume: settings.musicVolume,
      onElapsed: _onAudioElapsed,
      onEnded: _onListeningEnded,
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

  void _resumeListening() {
    final maxMs = isArena ? _arenaRoundMs : _buzzTrackMs;
    _clipPlayer.resumeContinuous(
      remainingMs: maxMs - trackElapsedMs,
      baseElapsedMs: trackElapsedMs,
      volume: settings.musicVolume,
      onElapsed: _onAudioElapsed,
      onEnded: _onListeningEnded,
    );
  }

  void _onAudioElapsed(int ms) {
    if (_disposed || phase != PartyPhase.listening) return;
    trackElapsedMs = ms;
    progressNotifier.value = _computeActiveProgress();
    if (isArena) {
      final remSec = ((_arenaRoundMs - ms) / 1000.0).ceil();
      if (remSec > 0 && remSec <= 3 && remSec < _lastTickSec) {
        _lastTickSec = remSec;
        _sfxPlayer.play(SfxType.tick);
      }
      _maybeBroadcastThrottledProgress();
    }
  }

  void _onListeningEnded() {
    if (_disposed || phase != PartyPhase.listening) return;
    if (isArena) {
      _finalizeArenaRound();
      return;
    }
    final q = currentQuestion;
    if (q != null) unawaited(MistakesStore.instance.addMistake(q.targetTrack));
    outcomeMessage = 'Время трека истекло';
    _revealRound();
  }

  void _startAnswerCountdown() {
    _cancelAnswerTimer();
    _answerTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_disposed || phase != PartyPhase.answering || activeResponder == null) {
        timer.cancel();
        return;
      }
      answerRemainingMs -= 100;
      progressNotifier.value = _computeActiveProgress();
      final secLeft = (answerRemainingMs / 1000.0).ceil();
      if (secLeft > 0 && secLeft <= 3 && secLeft < _lastTickSec) {
        _lastTickSec = secLeft;
        _sfxPlayer.play(SfxType.tick);
      }
      if (answerRemainingMs <= 0) {
        answerRemainingMs = 0;
        progressNotifier.value = 0.0;
        timer.cancel();
        _resolveBuzzerAttempt(activeResponder!, isCorrect: false);
      } else {
        _maybeBroadcastThrottledProgress();
      }
    });
  }

  void _startFreezeTicker() {
    _freezeTicker?.cancel();
    _freezeTicker = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      _syncAndNotify();
      if (server.teams.every((t) => !t.isFrozenNow)) timer.cancel();
    });
  }

  void _onMatchExpired() {
    if (_disposed || phase == PartyPhase.finished) return;
    _cancelAllTimers();
    unawaited(_clipPlayer.stop());
    _finishMatch();
  }

  void _maybeBroadcastThrottledProgress() {
    final now = DateTime.now();
    if (now.difference(_lastProgressBroadcast).inMilliseconds < _wsProgressThrottleMs) {
      return;
    }
    _broadcastStateOnly();
  }

  void _broadcastStateOnly() {
    if (_disposed) return;
    _lastProgressBroadcast = DateTime.now();
    final q = currentQuestion;
    final sendOptions = (isArena && phase == PartyPhase.listening) ||
        (!isArena && phase == PartyPhase.answering);
    final opts = (sendOptions && q != null)
        ? q.options.map((t) => {'title': t.title, 'artist': t.artist}).toList()
        : const <Map<String, String>>[];

    server.broadcastState({
      'phase': phase.name,
      'countdown': countdownValue,
      'activeResponder': activeResponderId ?? '',
      'answerStyle': config.answerStyle.name,
      'progress': activeProgress,
      'options': opts,
      'revealTitle': phase == PartyPhase.revealed ? (q?.targetTrack.title ?? '') : '',
      'revealArtist': phase == PartyPhase.revealed ? (q?.targetTrack.artist ?? '') : '',
      'outcome': outcomeMessage,
    });
  }

  void _syncAndNotify() {
    if (_disposed) return;
    _broadcastStateOnly();
    notifyListeners();
  }

  void _setPhase(PartyPhase next) {
    if (_disposed) return;
    phase = next;
    _syncAndNotify();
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

  @override
  void dispose() {
    _disposed = true;
    server.onBuzz = null;
    server.onAnswer = null;
    _cancelAllTimers();
    _matchTimer?.dispose();
    _preloader.clear();
    progressNotifier.dispose();
    unawaited(_clipPlayer.dispose());
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }
}
