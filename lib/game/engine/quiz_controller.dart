import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../core/storage/mistakes_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/stats_store.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/models/quiz_question.dart';
import '../../data/providers/provider_registry.dart';
import '../audio/clip_player.dart';
import '../audio/sfx_player.dart';
import '../audio/silence_skipper.dart';
import '../audio/track_preloader.dart';
import 'match_timer.dart';
import 'options_generator.dart';
import 'quiz_round_loader.dart';
import 'quiz_stats.dart';
import 'track_queue.dart';

enum QuizPhase {
  loadingPool,
  loadingTrack,
  playingClip,
  blitzListening,
  awaitingAnswer,
  verbalReveal,
  revealed,
  finished,
  error,
}

class QuizController extends ChangeNotifier {
  QuizController({
    required this.config,
    required this.settings,
    required this.registry,
  })  : _queue = TrackQueue(config: config, registry: registry),
        _clipPlayer = ClipPlayer(),
        _sfxPlayer = SfxPlayer(settings),
        _preloader = TrackPreloader(registry),
        _silenceSkipper = SilenceSkipper() {
    _roundLoader = QuizRoundLoader(
      config: config,
      settings: settings,
      queue: _queue,
      clipPlayer: _clipPlayer,
      preloader: _preloader,
      silenceSkipper: _silenceSkipper,
      optionsGenerator: OptionsGenerator(),
    );
    if (config.isTimed) {
      _matchTimer = MatchTimer(
        totalSeconds: config.timeLimitSeconds,
        onTick: _onTimerTick,
        onExpired: _onMatchTimeExpired,
      );
    }
  }

  static const int maxExtensionsPerTrack = 3;

  final MatchConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;
  final QuizStats stats = QuizStats(initialLives: 3);

  /// Изолированные нотификаторы прогресса — не перерисовывают весь QuizScreen 30 раз/сек.
  final ValueNotifier<double> clipProgressNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<int> blitzElapsedNotifier = ValueNotifier<int>(0);

  final TrackQueue _queue;
  final ClipPlayer _clipPlayer;
  final SfxPlayer _sfxPlayer;
  final TrackPreloader _preloader;
  final SilenceSkipper _silenceSkipper;
  late final QuizRoundLoader _roundLoader;
  MatchTimer? _matchTimer;

  QuizPhase phase = QuizPhase.loadingPool;
  QuizQuestion? currentQuestion;
  int? selectedOptionIndex;
  int? submittedYear;
  int? yearDelta;
  bool? lastAnswerCorrect;
  String? errorMessage;
  bool usedReplay = false;
  int extensionsUsed = 0;

  DateTime? _roundStartedAt;
  Timer? _autoNextTimer;
  bool _disposed = false;
  bool _matchRecorded = false;
  bool _answerTransitionLocked = false;
  bool _advancingRound = false;

  double get clipProgress => clipProgressNotifier.value;
  int get blitzElapsedMs => blitzElapsedNotifier.value;

  bool get isAudioPlaying =>
      phase == QuizPhase.playingClip || phase == QuizPhase.blitzListening;
  bool get isSurvival => config.format == GameFormat.survival;
  bool get isBlitz => config.format == GameFormat.blitz;
  bool get isGuessYear => config.format == GameFormat.guessYear;
  bool get canExtend =>
      !isBlitz &&
      !_answerTransitionLocked &&
      extensionsUsed < maxExtensionsPerTrack &&
      phase == QuizPhase.awaitingAnswer;
  String get resolvedTitle => _queue.resolvedTitle;
  String? get timerLabel => _matchTimer?.formatted;
  bool get isLowTime =>
      _matchTimer != null &&
      _matchTimer!.remainingSeconds > 0 &&
      _matchTimer!.remainingSeconds <= 10;

  QuizMode get activeClipMode {
    if (!isSurvival) return config.clipMode;
    if (stats.correctCount >= 10) return QuizMode.intro1s;
    if (stats.correctCount >= 5) return QuizMode.intro3s;
    return QuizMode.intro5s;
  }

  Future<void> start() async {
    _setPhase(QuizPhase.loadingPool);
    final ok = await _queue.loadInitial();
    if (_disposed) return;
    if (!ok) {
      errorMessage = config.isMistakesMode
          ? 'В копилке нет треков для повторения.'
          : (isGuessYear
              ? 'В этом плейлисте недостаточно треков с указанным годом релиза.'
              : 'В выбранной теме недостаточно треков (нужно минимум 4).');
      _setPhase(QuizPhase.error);
      return;
    }
    await _loadNextRound();
  }

  Future<void> extendClip() async {
    if (!canExtend) return;
    _hapticLight();
    extensionsUsed++;
    clipProgressNotifier.value = 0.0;
    _setPhase(QuizPhase.playingClip);
    final ok = await _clipPlayer.extendClip(
      extraMs: activeClipMode.extendStepMs,
      volume: settings.musicVolume,
      onProgress: _onClipProgress,
      onClipFinished: _onClipFinished,
    );
    if (!ok && !_disposed) _setPhase(QuizPhase.awaitingAnswer);
  }

  Future<void> replayClip() async {
    if (isBlitz ||
        _answerTransitionLocked ||
        (phase != QuizPhase.awaitingAnswer && phase != QuizPhase.playingClip)) {
      return;
    }
    _hapticLight();
    usedReplay = true;
    clipProgressNotifier.value = 0.0;
    _setPhase(QuizPhase.playingClip);
    final ok = await _clipPlayer.replayClip(
      volume: settings.musicVolume,
      onProgress: _onClipProgress,
      onClipFinished: _onClipFinished,
    );
    if (!ok && !_disposed) _setPhase(QuizPhase.awaitingAnswer);
  }

  Future<void> buzzBlitz() async {
    if (phase != QuizPhase.blitzListening || _answerTransitionLocked) return;
    _answerTransitionLocked = true;
    _hapticMedium();
    await _clipPlayer.pause();
    if (_disposed) return;
    _sfxPlayer.play(SfxType.buzzer);
    _answerTransitionLocked = false;
    _setPhase(
      config.answerStyle == AnswerStyle.verbal
          ? QuizPhase.verbalReveal
          : QuizPhase.awaitingAnswer,
    );
  }

  Future<void> revealVerbalAnswer() async {
    if (_answerTransitionLocked) return;
    if (phase != QuizPhase.playingClip &&
        phase != QuizPhase.awaitingAnswer &&
        phase != QuizPhase.blitzListening) {
      return;
    }
    _answerTransitionLocked = true;
    _hapticLight();
    await _clipPlayer.pause();
    if (_disposed) return;
    _answerTransitionLocked = false;
    _setPhase(QuizPhase.verbalReveal);
  }

  Future<void> submitVerbalResult(bool guessed) async {
    if (phase != QuizPhase.verbalReveal || _answerTransitionLocked) return;
    await _finalizeAnswer(isCorrect: guessed, chosenIndex: null);
  }

  Future<void> submitAnswer(int optionIndex) async {
    if (_answerTransitionLocked) return;
    if (phase != QuizPhase.playingClip && phase != QuizPhase.awaitingAnswer) return;
    final q = currentQuestion;
    if (q == null) return;
    await _finalizeAnswer(isCorrect: optionIndex == q.correctIndex, chosenIndex: optionIndex);
  }

  Future<void> submitYearGuess(int guessedYear) async {
    if (!isGuessYear || _answerTransitionLocked) return;
    if (phase != QuizPhase.playingClip && phase != QuizPhase.awaitingAnswer) {
      return;
    }
    final q = currentQuestion;
    final actualYear = q?.targetTrack.releaseYear;
    if (q == null || actualYear == null) return;

    // Синхронная блокировка ДО первого await — защита от двойного клика
    _answerTransitionLocked = true;
    _matchTimer?.pause();
    await _clipPlayer.pause();
    if (_disposed) return;

    final delta = (guessedYear - actualYear).abs();
    submittedYear = guessedYear;
    yearDelta = delta;
    final isCorrect = delta <= 5;
    lastAnswerCorrect = isCorrect;

    final enteredMania = stats.recordYearAnswer(
      deltaYears: delta,
      extensionsUsed: extensionsUsed,
      track: q.targetTrack,
    );

    if (isCorrect) {
      enteredMania ? _hapticHeavy() : _hapticLight();
      _sfxPlayer.play(enteredMania ? SfxType.combo : SfxType.correct);
    } else {
      _hapticVibrate();
      _sfxPlayer.play(SfxType.wrong);
    }

    unawaited(StatsStore.instance.recordSoloAnswer(
      isCorrect: isCorrect,
      mode: activeClipMode,
      currentStreak: stats.currentStreak,
      enteredMania: enteredMania,
      clearedMistake: false,
    ));

    _setPhase(QuizPhase.revealed);
    final previewMs = _silenceSkipper.computeRevealPreviewMs(q.targetTrack, activeClipMode);
    _clipPlayer.playRevealPreview(previewStartMs: previewMs, volume: settings.musicVolume);

    _cancelAutoNext();
    _autoNextTimer = Timer(const Duration(milliseconds: 3500), () {
      if (!_disposed && phase == QuizPhase.revealed) nextRound();
    });
  }

  Future<void> _finalizeAnswer({required bool isCorrect, int? chosenIndex}) async {
    final q = currentQuestion;
    if (q == null || _answerTransitionLocked) return;

    // Синхронная блокировка ДО первого await — исключает гонку двойного нажатия
    _answerTransitionLocked = true;
    _matchTimer?.pause();
    await _clipPlayer.pause();
    if (_disposed) return;

    final elapsedMs = isBlitz
        ? blitzElapsedMs
        : (_roundStartedAt == null
            ? 3000
            : DateTime.now().difference(_roundStartedAt!).inMilliseconds);

    selectedOptionIndex = chosenIndex;
    lastAnswerCorrect = isCorrect;

    final modeUsed = activeClipMode;
    final enteredMania = stats.recordAnswer(
      isCorrect: isCorrect,
      mode: modeUsed,
      responseTimeMs: elapsedMs,
      usedReplay: usedReplay,
      extensionsUsed: extensionsUsed,
      isSurvival: isSurvival,
      isBlitz: isBlitz,
      track: q.targetTrack,
    );

    var clearedMistake = false;
    if (isCorrect) {
      enteredMania ? _hapticHeavy() : _hapticLight();
      _sfxPlayer.play(enteredMania ? SfxType.combo : SfxType.correct);
      clearedMistake = await MistakesStore.instance.removeResolved(q.targetTrack);
    } else {
      _hapticVibrate();
      _sfxPlayer.play(SfxType.wrong);
      unawaited(MistakesStore.instance.addMistake(q.targetTrack));
    }
    if (_disposed) return;

    unawaited(StatsStore.instance.recordSoloAnswer(
      isCorrect: isCorrect,
      mode: modeUsed,
      currentStreak: stats.currentStreak,
      enteredMania: enteredMania,
      clearedMistake: clearedMistake,
    ));

    _setPhase(QuizPhase.revealed);

    if (!isBlitz) {
      final previewMs = _silenceSkipper.computeRevealPreviewMs(q.targetTrack, modeUsed);
      _clipPlayer.playRevealPreview(previewStartMs: previewMs, volume: settings.musicVolume);
    }

    _cancelAutoNext();
    _autoNextTimer = Timer(Duration(milliseconds: isBlitz ? 1400 : 3200), () {
      if (!_disposed && phase == QuizPhase.revealed) nextRound();
    });
  }

  Future<void> nextRound() async {
    if (_advancingRound || _disposed) return;
    _advancingRound = true;
    _cancelAutoNext();
    await _clipPlayer.pause();
    if (_disposed) return;
    final done = (_matchTimer?.isExpired ?? false) ||
        (isSurvival && stats.livesRemaining <= 0) ||
        (config.isMistakesMode && _queue.upcoming.isEmpty) ||
        (!config.isTimed && !config.isInfiniteTracks && stats.answeredCount >= config.trackLimit);
    if (done) {
      _finishMatch();
      return;
    }
    await _loadNextRound();
  }

  Future<void> finishEarly() async {
    if (_disposed || phase == QuizPhase.finished) return;
    _answerTransitionLocked = true;
    _advancingRound = true;
    _cancelAutoNext();
    _matchTimer?.pause();
    await _clipPlayer.stop();
    if (_disposed) return;
    _finishMatch();
  }

  void _finishMatch() {
    if (!_matchRecorded) {
      _matchRecorded = true;
      unawaited(StatsStore.instance.recordSoloMatchFinished(
        config: config,
        score: stats.score,
        correctCount: stats.correctCount,
        answeredCount: stats.answeredCount,
      ));
    }
    _setPhase(QuizPhase.finished);
  }

  Future<void> _loadNextRound() async {
    _answerTransitionLocked = false;
    selectedOptionIndex = null;
    submittedYear = null;
    yearDelta = null;
    lastAnswerCorrect = null;
    usedReplay = false;
    extensionsUsed = 0;
    clipProgressNotifier.value = 0.0;
    blitzElapsedNotifier.value = 0;
    _matchTimer?.pause();
    _setPhase(QuizPhase.loadingTrack);

    final loaded = await _roundLoader.loadAndStart(
      roundIndex: stats.answeredCount,
      activeMode: activeClipMode,
      isBlitz: isBlitz,
      isCancelled: () => _disposed,
      onTrackSkipped: () => stats.skippedTracksCount++,
      onStartingPlayback: () =>
          _setPhase(isBlitz ? QuizPhase.blitzListening : QuizPhase.playingClip),
      onClipProgress: _onClipProgress,
      onClipFinished: _onClipFinished,
      onBlitzElapsed: (ms) {
        if (_disposed || phase != QuizPhase.blitzListening) return;
        blitzElapsedNotifier.value = ms;
        clipProgressNotifier.value = (ms / 25000.0).clamp(0.0, 1.0);
      },
      onBlitzEnded: () {
        if (!_disposed && phase == QuizPhase.blitzListening) buzzBlitz();
      },
    );

    _advancingRound = false;
    if (_disposed) return;
    if (loaded != null) {
      currentQuestion = loaded.question;
      _roundStartedAt = DateTime.now();
      _matchTimer?.startOrResume();
      notifyListeners();
      return;
    }
    if (config.isMistakesMode && stats.answeredCount > 0) {
      _finishMatch();
      return;
    }
    errorMessage = 'Не удалось воспроизвести треки. Проверьте сеть или журнал логов.';
    _setPhase(QuizPhase.error);
  }

  void _onTimerTick(int remainingSec) {
    if (_disposed) return;
    if (remainingSec > 0 && remainingSec <= 10) {
      _sfxPlayer.play(SfxType.tick);
    }
    notifyListeners();
  }

  void _onClipProgress(double value) {
    if (_disposed || phase != QuizPhase.playingClip) return;
    clipProgressNotifier.value = value;
  }

  void _onClipFinished() {
    if (_disposed || phase != QuizPhase.playingClip) return;
    _setPhase(QuizPhase.awaitingAnswer);
  }

  void _onMatchTimeExpired() {
    if (_disposed || phase == QuizPhase.finished) return;
    _answerTransitionLocked = true;
    _cancelAutoNext();
    _clipPlayer.stop();
    _finishMatch();
  }

  void _hapticLight() {
    if (Platform.isAndroid) HapticFeedback.lightImpact();
  }

  void _hapticMedium() {
    if (Platform.isAndroid) HapticFeedback.mediumImpact();
  }

  void _hapticHeavy() {
    if (Platform.isAndroid) HapticFeedback.heavyImpact();
  }

  void _hapticVibrate() {
    if (Platform.isAndroid) HapticFeedback.vibrate();
  }

  void _setPhase(QuizPhase next) {
    if (_disposed) return;
    phase = next;
    notifyListeners();
  }

  void _cancelAutoNext() {
    _autoNextTimer?.cancel();
    _autoNextTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelAutoNext();
    _matchTimer?.dispose();
    _preloader.clear();
    clipProgressNotifier.dispose();
    blitzElapsedNotifier.dispose();
    unawaited(_clipPlayer.dispose());
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }
}
