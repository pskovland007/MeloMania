import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/models/quiz_question.dart';
import '../../data/models/track_model.dart';
import '../audio/clip_player.dart';
import '../audio/silence_skipper.dart';
import '../audio/track_preloader.dart';
import 'options_generator.dart';
import 'session_history.dart';
import 'track_queue.dart';

class LoadedRound {
  const LoadedRound({required this.question, required this.track});
  final QuizQuestion question;
  final TrackModel track;
}

class QuizRoundLoader {
  QuizRoundLoader({
    required this.config,
    required this.settings,
    required this.queue,
    required this.clipPlayer,
    required this.preloader,
    required this.silenceSkipper,
    required this.optionsGenerator,
  });

  final MatchConfig config;
  final SettingsStore settings;
  final TrackQueue queue;
  final ClipPlayer clipPlayer;
  final TrackPreloader preloader;
  final SilenceSkipper silenceSkipper;
  final OptionsGenerator optionsGenerator;

  Future<LoadedRound?> loadAndStart({
    required int roundIndex,
    required QuizMode activeMode,
    required bool isBlitz,
    required bool Function() isCancelled,
    required void Function() onTrackSkipped,
    required void Function() onStartingPlayback,
    required void Function(double progress) onClipProgress,
    required void Function() onClipFinished,
    required void Function(int elapsedMs) onBlitzElapsed,
    required void Function() onBlitzEnded,
  }) async {
    final fromChorus = config.effectiveStartFromChorus;

    for (var fail = 0; fail < 8 && !isCancelled(); fail++) {
      final target = await queue.next();
      if (isCancelled() || target == null) break;
      for (final next in queue.upcoming.take(2)) {
        preloader.preload(next);
      }

      final url = await preloader.getOrResolve(target);
      if (isCancelled()) return null;
      if (url == null || url.isEmpty) {
        _skip(target, 'Нет прямой ссылки потока', onTrackSkipped);
        continue;
      }

      final question = optionsGenerator.buildQuestion(
        target: target,
        pool: queue.pool,
        roundIndex: roundIndex,
        totalRounds: config.isTimed || config.isInfiniteTracks ? 0 : config.trackLimit,
        answerStyle: config.answerStyle,
      );

      onStartingPlayback();
      final ok = isBlitz
          ? await clipPlayer.playContinuous(
              url: url,
              startMs: silenceSkipper.computeBlitzStartMs(
                target,
                skipIntroSilence: settings.skipIntroSilence,
                startFromChorus: fromChorus,
              ),
              volume: settings.musicVolume,
              onElapsed: onBlitzElapsed,
              onEnded: onBlitzEnded,
            )
          : await clipPlayer.playClip(
              url: url,
              startMs: silenceSkipper.computeStartMs(
                target,
                activeMode,
                skipIntroSilence: settings.skipIntroSilence,
                startFromChorus: fromChorus,
              ),
              durationMs: activeMode.clipDurationMs,
              volume: settings.musicVolume,
              onProgress: onClipProgress,
              onClipFinished: onClipFinished,
            );
      if (isCancelled()) return null;
      if (ok) {
        SessionHistory.instance.markPlayed(target);
        return LoadedRound(question: question, track: target);
      }
      _skip(target, 'Сбой воспроизведения', onTrackSkipped);
    }
    return null;
  }

  void _skip(TrackModel track, String reason, void Function() onTrackSkipped) {
    onTrackSkipped();
    preloader.invalidate(track);
    AppLogger.instance.warn('QUIZ', 'Автопропуск "${track.artist} — ${track.title}": $reason');
  }
}
