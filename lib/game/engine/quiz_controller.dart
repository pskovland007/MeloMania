import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/models/quiz_question.dart';
import '../../data/models/track_model.dart';
import '../../data/providers/provider_registry.dart';
import '../audio/clip_player.dart';
import '../audio/sfx_player.dart';
import '../audio/silence_skipper.dart';
import '../audio/track_preloader.dart';
import 'options_generator.dart';
import 'quiz_stats.dart';
import 'track_queue.dart';

enum QuizPhase {
  loadingPool,
  loadingTrack,
  playingClip,
  awaitingAnswer,
  revealed,
  finished,
  error,
}

class QuizController extends ChangeNotifier {
  QuizController({
    required this.playlist,
    required this.mode,
    required this.settings,
    required this.registry,
  })  : _queue = TrackQueue(playlist: playlist, registry: registry),
        _clipPlayer = ClipPlayer(),
        _sfxPlayer = SfxPlayer(settings),
        _preloader = TrackPreloader(registry),
        _silenceSkipper = SilenceSkipper(),
        _optionsGenerator = OptionsGenerator();

  final PlaylistModel playlist;
  final QuizMode mode;
  final SettingsStore settings;
  final ProviderRegistry registry;
  final QuizStats stats = QuizStats();

  final TrackQueue _queue;
  final ClipPlayer _clipPlayer;
  final SfxPlayer _sfxPlayer;
  final TrackPreloader _preloader;
  final SilenceSkipper _silenceSkipper;
  final OptionsGenerator _optionsGenerator;

  QuizPhase phase = QuizPhase.loadingPool;
  QuizQuestion? currentQuestion;
  int? selectedOptionIndex;
  bool? lastAnswerCorrect;
  String? errorMessage;
  double clipProgress = 0.0;
  bool usedReplay = false;

  DateTime? _roundStartedAt;
  Timer? _autoNextTimer;
  bool _disposed = false;

  bool get isAudioPlaying => phase == QuizPhase.playingClip;
  bool get isInfinite => settings.tracksPerRound <= 0;

  Future<void> start() async {
    _setPhase(QuizPhase.loadingPool);
    final ok = await _queue.loadInitial();
    if (_disposed) return;
    if (!ok) {
      errorMessage = 'В выбранной категории недостаточно треков (нужно минимум 4).';
      _setPhase(QuizPhase.error);
      return;
    }
    await _loadNextRound();
  }

  Future<void> replayClip() async {
    if (phase != QuizPhase.awaitingAnswer && phase != QuizPhase.playingClip) return;
    usedReplay = true;
    clipProgress = 0.0;
    _setPhase(QuizPhase.playingClip);
    final ok = await _clipPlayer.replayClip(
      volume: settings.musicVolume,
      onProgress: _onClipProgress,
      onClipFinished: _onClipFinished,
    );
    if (!ok && !_disposed) _setPhase(QuizPhase.awaitingAnswer);
  }

  Future<void> submitAnswer(int optionIndex) async {
    if (phase != QuizPhase.playingClip && phase != QuizPhase.awaitingAnswer) return;
    final question = currentQuestion;
    if (question == null) return;

    await _clipPlayer.pause();
    final elapsedMs = _roundStartedAt == null
        ? 3000
        : DateTime.now().difference(_roundStartedAt!).inMilliseconds;

    selectedOptionIndex = optionIndex;
    final isCorrect = optionIndex == question.correctIndex;
    lastAnswerCorrect = isCorrect;

    final enteredMania = stats.recordAnswer(
      isCorrect: isCorrect,
      mode: mode,
      responseTimeMs: elapsedMs,
      usedReplay: usedReplay,
    );
    _sfxPlayer.play(
      isCorrect ? (enteredMania ? SfxType.combo : SfxType.correct) : SfxType.wrong,
    );
    _setPhase(QuizPhase.revealed);

    final previewMs = _silenceSkipper.computeRevealPreviewMs(question.targetTrack, mode);
    _clipPlayer.playRevealPreview(previewStartMs: previewMs, volume: settings.musicVolume);

    _cancelAutoNext();
    _autoNextTimer = Timer(const Duration(milliseconds: 3400), () {
      if (!_disposed && phase == QuizPhase.revealed) nextRound();
    });
  }

  Future<void> nextRound() async {
    _cancelAutoNext();
    await _clipPlayer.pause();
    if (settings.tracksPerRound > 0 && stats.answeredCount >= settings.tracksPerRound) {
      _setPhase(QuizPhase.finished);
      return;
    }
    await _loadNextRound();
  }

  Future<void> finishEarly() async {
    _cancelAutoNext();
    await _clipPlayer.stop();
    _setPhase(QuizPhase.finished);
  }

  Future<void> _loadNextRound() async {
    selectedOptionIndex = null;
    lastAnswerCorrect = null;
    usedReplay = false;
    clipProgress = 0.0;
    _setPhase(QuizPhase.loadingTrack);

    for (var fail = 0; fail < 8 && !_disposed; fail++) {
      final target = await _queue.next();
      if (_disposed || target == null) break;
      for (final next in _queue.upcoming.take(2)) {
        _preloader.preload(next);
      }

      final url = await _preloader.getOrResolve(target);
      if (_disposed) return;
      if (url == null || url.isEmpty) {
        _skipTrack(target, 'Нет прямой ссылки потока');
        continue;
      }

      currentQuestion = _optionsGenerator.buildQuestion(
        target: target,
        pool: _queue.pool,
        roundIndex: stats.answeredCount,
        totalRounds: settings.tracksPerRound,
      );
      final startMs = _silenceSkipper.computeStartMs(
        target,
        mode,
        skipIntroSilence: settings.skipIntroSilence,
      );

      _setPhase(QuizPhase.playingClip);
      final ok = await _clipPlayer.playClip(
        url: url,
        startMs: startMs,
        durationMs: mode.clipDurationMs,
        volume: settings.musicVolume,
        onProgress: _onClipProgress,
        onClipFinished: _onClipFinished,
      );
      if (_disposed) return;
      if (ok) {
        _roundStartedAt = DateTime.now();
        return;
      }
      _skipTrack(target, 'Сбой воспроизведения');
    }

    if (!_disposed) {
      errorMessage = 'Не удалось воспроизвести треки категории. Проверьте сеть или журнал логов.';
      _setPhase(QuizPhase.error);
    }
  }

  void _skipTrack(TrackModel track, String reason) {
    stats.skippedTracksCount++;
    _preloader.invalidate(track);
    AppLogger.instance.warn('QUIZ', 'Автопропуск "${track.artist} — ${track.title}": $reason');
  }

  void _onClipProgress(double value) {
    if (_disposed || phase != QuizPhase.playingClip) return;
    clipProgress = value;
    notifyListeners();
  }

  void _onClipFinished() {
    if (_disposed || phase != QuizPhase.playingClip) return;
    _setPhase(QuizPhase.awaitingAnswer);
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
    _preloader.clear();
    _clipPlayer.dispose();
    _sfxPlayer.dispose();
    super.dispose();
  }
}
