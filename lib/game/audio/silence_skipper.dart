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
    bool? startFromChorus,
  }) {
    final durationMs = track.durationMs;

    if (mode.isFlash) {
      return _computeRatioStartMs(durationMs, mode.clipDurationMs, 0.28, 0.65);
    }
    final useChorus = startFromChorus ?? mode.isChorus;
    if (useChorus) {
      return _computeRatioStartMs(durationMs, mode.clipDurationMs, 0.29, 0.36);
    }

    if (!skipIntroSilence) return 0;

    final baseOffsetMs = mode == QuizMode.intro1s ? 1100 : 850;
    if (durationMs > 0) {
      final maxSafe = durationMs - mode.clipDurationMs - 1500;
      if (maxSafe <= 0) return 0;
      return baseOffsetMs.clamp(0, maxSafe);
    }
    return baseOffsetMs;
  }

  int computeBlitzStartMs(
    TrackModel track, {
    required bool skipIntroSilence,
    bool startFromChorus = false,
  }) {
    if (startFromChorus) {
      return _computeRatioStartMs(track.durationMs, 15000, 0.29, 0.36);
    }
    if (!skipIntroSilence) return 0;
    const baseOffsetMs = 850;
    if (track.durationMs > 10000) return baseOffsetMs;
    return 0;
  }

  int computeRevealPreviewMs(TrackModel track, QuizMode mode) {
    final durationMs = track.durationMs;
    if (mode.isChorus) {
      return _computeRatioStartMs(durationMs, 3500, 0.30, 0.34);
    }
    if (durationMs > 40000) return (durationMs * 0.30).round();
    return 0;
  }

  int _computeRatioStartMs(
    int durationMs,
    int clipDurationMs,
    double minRatio,
    double maxRatio,
  ) {
    if (durationMs <= 0) return 45000;
    final ratio = minRatio + _random.nextDouble() * (maxRatio - minRatio);
    final target = (durationMs * ratio).round();
    final maxStart = durationMs - clipDurationMs - 2000;
    if (maxStart <= 0) return 0;
    return target.clamp(0, maxStart);
  }
}
