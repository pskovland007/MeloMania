import 'dart:async';
import 'package:media_kit/media_kit.dart';
import '../../core/logger/app_logger.dart';

class ClipPlayer {
  ClipPlayer() : _player = Player() {
    _posSub = _player.stream.position.listen((p) {
      _lastPosMs = p.inMilliseconds;
      _notifyStateChange();
    });
    _durSub = _player.stream.duration.listen((d) {
      _lastDurMs = d.inMilliseconds;
      _notifyStateChange();
    });
    _playSub = _player.stream.playing.listen((playing) {
      _isPlaying = playing;
      _notifyStateChange();
    });
    _bufSub = _player.stream.buffering.listen((b) {
      _isBuffering = b;
      _notifyStateChange();
    });
    _errSub = _player.stream.error.listen((err) {
      if (err.trim().isNotEmpty) {
        _lastError = err;
        AppLogger.instance.warn('AUDIO', 'Ошибка media_kit: $err');
        _notifyStateChange();
      }
    });
  }

  final Player _player;
  late final StreamSubscription<Duration> _posSub;
  late final StreamSubscription<Duration> _durSub;
  late final StreamSubscription<bool> _playSub;
  late final StreamSubscription<bool> _bufSub;
  late final StreamSubscription<String> _errSub;

  Timer? _tickTimer;
  void Function()? _stateHook;
  int _sessionId = 0;
  int _lastPosMs = 0;
  int _lastDurMs = 0;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _disposed = false;
  String? _lastError;
  String? _loadedUrl;
  int _clipStartMs = 0;
  int _clipDurationMs = 3000;

  void _notifyStateChange() {
    _stateHook?.call();
  }

  void _resetTrackTracking() {
    _lastPosMs = 0;
    _lastDurMs = 0;
    _isPlaying = false;
    _isBuffering = true;
    _lastError = null;
  }

  Future<bool> playClip({
    required String url,
    required int startMs,
    required int durationMs,
    required double volume,
    required void Function(double progress) onProgress,
    required void Function() onClipFinished,
  }) async {
    if (_disposed) return false;
    final session = ++_sessionId;
    _cancelTimer();
    _stateHook = null;
    _resetTrackTracking();
    _loadedUrl = url;
    _clipStartMs = startMs;
    _clipDurationMs = durationMs;

    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      await _player.open(Media(url), play: true);
      if (!await _waitForAudioStart(session, seekMs: startMs)) return false;
      _startWindow(session, durationMs, onProgress, onClipFinished);
      return true;
    } catch (e, st) {
      AppLogger.instance.error('AUDIO', 'Сбой запуска клипа', e, st);
      return false;
    }
  }

  Future<bool> playContinuous({
    required String url,
    required int startMs,
    required double volume,
    required void Function(int elapsedMs) onElapsed,
    required void Function() onEnded,
    int maxDurationMs = 45000,
  }) async {
    if (_disposed) return false;
    final session = ++_sessionId;
    _cancelTimer();
    _stateHook = null;
    _resetTrackTracking();
    _loadedUrl = url;
    _clipStartMs = startMs;
    _clipDurationMs = maxDurationMs;

    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      await _player.open(Media(url), play: true);
      if (!await _waitForAudioStart(session, seekMs: startMs)) return false;
      _startWindow(
        session,
        maxDurationMs,
        (progress) => onElapsed((progress * maxDurationMs).round()),
        onEnded,
      );
      return true;
    } catch (e, st) {
      AppLogger.instance.error('AUDIO', 'Сбой запуска непрерывного трека', e, st);
      return false;
    }
  }

  Future<bool> resumeContinuous({
    required int remainingMs,
    required int baseElapsedMs,
    required double volume,
    required void Function(int totalElapsedMs) onElapsed,
    required void Function() onEnded,
  }) async {
    if (_disposed || _loadedUrl == null) return false;
    final safeRemaining = remainingMs.clamp(2000, 45000);
    final session = ++_sessionId;
    _cancelTimer();
    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      await _player.play();
      _startWindow(
        session,
        safeRemaining,
        (progress) => onElapsed(baseElapsedMs + (progress * safeRemaining).round()),
        onEnded,
      );
      return true;
    } catch (e) {
      AppLogger.instance.warn('AUDIO', 'Сбой продолжения трека: $e');
      return false;
    }
  }

  Future<bool> extendClip({
    required int extraMs,
    required double volume,
    required void Function(double progress) onProgress,
    required void Function() onClipFinished,
  }) async {
    if (_disposed || _loadedUrl == null) return false;
    final session = ++_sessionId;
    _cancelTimer();
    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      await _player.play();
      _startWindow(session, extraMs, onProgress, onClipFinished);
      return true;
    } catch (e) {
      AppLogger.instance.warn('AUDIO', 'Сбой дослушивания: $e');
      return false;
    }
  }

  Future<bool> replayClip({
    required double volume,
    required void Function(double progress) onProgress,
    required void Function() onClipFinished,
  }) async {
    if (_disposed || _loadedUrl == null) return false;
    final session = ++_sessionId;
    _cancelTimer();
    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      await _player.seek(Duration(milliseconds: _clipStartMs));
      await _player.play();
      if (!await _waitSeek(session, _clipStartMs)) return false;
      _startWindow(session, _clipDurationMs, onProgress, onClipFinished);
      return true;
    } catch (e) {
      AppLogger.instance.warn('AUDIO', 'Сбой повтора отрывка: $e');
      return false;
    }
  }

  Future<void> playRevealPreview({
    required int previewStartMs,
    required double volume,
    int previewDurationMs = 2600,
  }) async {
    if (_disposed || _loadedUrl == null) return;
    final session = ++_sessionId;
    _cancelTimer();
    try {
      await _player.setVolume((volume * 100.0).clamp(0.0, 100.0));
      if (previewStartMs > 0) {
        await _player.seek(Duration(milliseconds: previewStartMs));
      }
      await _player.play();
      _tickTimer = Timer(Duration(milliseconds: previewDurationMs), () {
        if (session == _sessionId && !_disposed) _player.pause();
      });
    } catch (e) {
      AppLogger.instance.debug('AUDIO', 'Превью ответа не запустилось: $e');
    }
  }

  Future<void> pause() async {
    _sessionId++;
    _stateHook?.call();
    _stateHook = null;
    _cancelTimer();
    if (!_disposed) await _player.pause();
  }

  Future<void> stop() async {
    _sessionId++;
    _stateHook?.call();
    _stateHook = null;
    _cancelTimer();
    _loadedUrl = null;
    if (!_disposed) await _player.stop();
  }

  /// Событийное ожидание старта аудио через Completer вместо polling-цикла.
  Future<bool> _waitForAudioStart(int session, {required int seekMs}) {
    final completer = Completer<bool>();
    final watch = Stopwatch()..start();
    var seekIssued = seekMs <= 0;
    var seekInProgress = false;
    var effectiveSeekMs = seekMs;
    Timer? hardTimeout;
    Timer? fallbackCheck;

    void finish(bool ok) {
      if (completer.isCompleted) return;
      hardTimeout?.cancel();
      fallbackCheck?.cancel();
      _stateHook = null;
      completer.complete(ok);
    }

    void evaluate() {
      if (completer.isCompleted) return;
      if (session != _sessionId || _disposed || _lastError != null) {
        finish(false);
        return;
      }

      final durMs = _lastDurMs > 0 ? _lastDurMs : _player.state.duration.inMilliseconds;
      if (!seekIssued && !seekInProgress && (durMs > 0 || _lastPosMs > 0)) {
        seekInProgress = true;
        final safe =
            durMs > 0 ? seekMs.clamp(0, (durMs - 1500).clamp(0, durMs)) : seekMs;
        effectiveSeekMs = safe;
        _player.seek(Duration(milliseconds: safe)).then((_) {
          seekIssued = true;
          seekInProgress = false;
          evaluate();
        }).catchError((Object e) {
          AppLogger.instance.warn('AUDIO', 'Ошибка seek($safe): $e');
          seekIssued = true;
          seekInProgress = false;
          evaluate();
        });
        return;
      }

      final playing = _isPlaying || _player.state.playing;
      if (seekIssued && playing && !_isBuffering) {
        if (effectiveSeekMs <= 0 &&
            (_lastPosMs > 20 || watch.elapsedMilliseconds > 450)) {
          finish(true);
          return;
        }
        if (effectiveSeekMs > 0 &&
            (_lastPosMs >= effectiveSeekMs - 450 || watch.elapsedMilliseconds > 1800)) {
          finish(true);
          return;
        }
      }
    }

    _stateHook = evaluate;
    hardTimeout = Timer(const Duration(seconds: 7), () => finish(false));
    // Редкая подстраховка на случай, если плеер не прислал повторное событие после 450/1800 мс
    fallbackCheck = Timer.periodic(const Duration(milliseconds: 250), (_) => evaluate());
    evaluate();
    return completer.future;
  }

  Future<bool> _waitSeek(int session, int targetMs) {
    final completer = Completer<bool>();
    Timer? timeout;

    void finish(bool ok) {
      if (completer.isCompleted) return;
      timeout?.cancel();
      _stateHook = null;
      completer.complete(ok);
    }

    void evaluate() {
      if (completer.isCompleted) return;
      if (session != _sessionId || _disposed) {
        finish(false);
        return;
      }
      if (!_isBuffering && (_lastPosMs - targetMs).abs() < 600) {
        finish(true);
      }
    }

    _stateHook = evaluate;
    timeout = Timer(
      const Duration(milliseconds: 1500),
      () => finish(session == _sessionId && !_disposed),
    );
    evaluate();
    return completer.future;
  }

  void _startWindow(
    int session,
    int durationMs,
    void Function(double) onProgress,
    void Function() onFinished,
  ) {
    final anchorPosMs = _lastPosMs;
    var activeMs = 0;
    var lastTick = DateTime.now();

    _tickTimer = Timer.periodic(const Duration(milliseconds: 33), (timer) {
      if (session != _sessionId || _disposed) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final deltaMs = now.difference(lastTick).inMilliseconds;
      lastTick = now;
      if ((_isPlaying || _player.state.playing) && !_isBuffering) {
        activeMs += deltaMs;
      }

      final posDelta = (_lastPosMs - anchorPosMs).clamp(0, durationMs + 500);
      final effectiveMs = posDelta > 0 ? posDelta : activeMs;
      onProgress((effectiveMs / durationMs).clamp(0.0, 1.0));

      if (effectiveMs >= durationMs || activeMs >= durationMs + 350) {
        timer.cancel();
        _player.pause();
        onProgress(1.0);
        onFinished();
      }
    });
  }

  void _cancelTimer() {
    _tickTimer?.cancel();
    _tickTimer = null;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _sessionId++;
    _stateHook?.call();
    _stateHook = null;
    _cancelTimer();
    await _posSub.cancel();
    await _durSub.cancel();
    await _playSub.cancel();
    await _bufSub.cancel();
    await _errSub.cancel();
    await _player.dispose();
  }
}
