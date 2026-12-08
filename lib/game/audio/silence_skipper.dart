import 'dart:math';
import '../../data/models/quiz_mode.dart';
import '../../data/models/track_model.dart';

class SilenceSkipper {
  SilenceSkipper({Random? random}) : _random = random ?? Random();

  final Random _random;

  int computeStartMs(
    TrackModel track,
    QuizMode mode, {
    required bool skipIntroSilence,
  }) {
    final durationMs = track.durationMs;

    if (mode.isChorus) {
      return _computeChorusStartMs(durationMs, mode.clipDurationMs);
    }

    if (!skipIntroSilence) return 0;

    // Отсечение пустого вступления и тихого fade-in на старте трека
    final baseOffsetMs = mode == QuizMode.intro1s ? 1100 : 850;
    if (durationMs > 0) {
      final maxSafe = durationMs - mode.clipDurationMs - 1500;
      if (maxSafe <= 0) return 0;
      return baseOffsetMs.clamp(0, maxSafe);
    }
    return baseOffsetMs;
  }

  int computeRevealPreviewMs(TrackModel track, QuizMode mode) {
    final durationMs = track.durationMs;
    if (mode.isChorus) {
      return _computeChorusStartMs(durationMs, 3500);
    }
    if (durationMs > 40000) {
      return (durationMs * 0.30).round();
    }
    return 0;
  }

  int _computeChorusStartMs(int durationMs, int clipDurationMs) {
    if (durationMs <= 0) return 45000;
    // 32% длительности с разбросом ±3% (29%..35%)
    final jitter = (_random.nextDouble() * 0.06) - 0.03;
    final ratio = 0.32 + jitter;
    final target = (durationMs * ratio).round();
    final maxStart = durationMs - clipDurationMs - 2000;
    if (maxStart <= 0) return 0;
    return target.clamp(0, maxStart);
  }
}
