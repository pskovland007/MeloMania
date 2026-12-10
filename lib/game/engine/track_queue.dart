import 'dart:math';
import '../../core/logger/app_logger.dart';
import '../../core/storage/mistakes_store.dart';
import '../../data/models/artist_cleaner.dart';
import '../../data/models/match_config.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';
import '../../data/providers/provider_registry.dart';
import 'session_history.dart';

class TrackQueue {
  TrackQueue({
    required this.config,
    required this.registry,
    Random? random,
  }) : _random = random ?? Random();

  final MatchConfig config;
  final ProviderRegistry registry;
  final Random _random;

  final List<TrackModel> _pool = [];
  final List<TrackModel> _queue = [];
  PlaylistModel? _activePlaylist;

  List<TrackModel> get pool => List.unmodifiable(_pool);
  List<TrackModel> get upcoming => List.unmodifiable(_queue);
  String get resolvedTitle {
    if (config.isMistakesMode) return 'Работа над ошибками';
    if (config.usesRoulettePool) {
      return config.format == GameFormat.guessYear
          ? 'Рулетка • Год'
          : 'Жанровая рулетка';
    }
    if (config.format == GameFormat.guessYear) {
      return _activePlaylist != null
          ? '${_activePlaylist!.title} • Год'
          : 'Угадай год';
    }
    return _activePlaylist?.title ?? config.headerTitle;
  }

  Future<bool> loadInitial() async {
    if (config.isMistakesMode) {
      return _loadMistakesPool();
    }

    List<TrackModel> loaded;
    if (config.usesRoulettePool) {
      loaded = await registry.loadRouletteTracks(limit: 65);
    } else {
      _activePlaylist = config.playlist;
      if (_activePlaylist == null || config.isRandomTheme) {
        _activePlaylist = await registry.pickRandomPopularPlaylist();
      }
      if (_activePlaylist == null) return false;
      loaded = await registry.loadTracks(_activePlaylist!, limit: 75);
    }

    var valid = loaded.where((t) => t.title.isNotEmpty).toList();
    if (config.format == GameFormat.guessYear) {
      valid = valid.where((t) => t.hasValidYear).toList();
    }

    // Отсеиваем треки с заглушкой сборника вместо артиста, если хватает нормальных
    final withRealArtist = valid
        .where((t) => !ArtistCleaner.isGenericCompilationArtist(t.artist))
        .toList();
    if (withRealArtist.length >= 6) {
      valid = withRealArtist;
    }

    if (valid.length < 4) return false;

    _pool
      ..clear()
      ..addAll(valid);
    _refill(preferUnplayed: true);
    return true;
  }

  Future<bool> _loadMistakesPool() async {
    await MistakesStore.instance.init();
    final mistakes = List<TrackModel>.from(MistakesStore.instance.tracks);
    if (mistakes.isEmpty) return false;

    final distractors = <TrackModel>[...mistakes];
    if (distractors.length < 8) {
      final cats = await registry.loadCategories();
      if (cats.isNotEmpty) {
        final extra = await registry.loadTracks(cats.first, limit: 25);
        for (final t in extra) {
          if (!distractors.any((e) => e.uniqueKey == t.uniqueKey)) {
            distractors.add(t);
          }
        }
      }
    }
    if (distractors.length < 4) return false;

    _pool
      ..clear()
      ..addAll(distractors);
    _queue
      ..clear()
      ..addAll(mistakes)
      ..shuffle(_random);
    return true;
  }

  Future<TrackModel?> next() async {
    if (_queue.isEmpty) {
      if (config.isMistakesMode) return null;
      await _replenish();
    }
    if (_queue.isEmpty) return null;
    return _queue.removeAt(0);
  }

  Future<void> _replenish() async {
    if (_activePlaylist?.kind == PlaylistKind.wave) {
      var more = await registry.loadTracks(_activePlaylist!, limit: 25);
      if (config.format == GameFormat.guessYear) {
        more = more.where((t) => t.hasValidYear).toList();
      }
      if (more.isNotEmpty) {
        for (final t in more) {
          if (!_pool.any((e) => e.uniqueKey == t.uniqueKey)) _pool.add(t);
        }
        final fresh = more.where((t) => !SessionHistory.instance.hasPlayed(t)).toList();
        _queue.addAll((fresh.isNotEmpty ? fresh : more)..shuffle(_random));
        return;
      }
    }
    _refill(preferUnplayed: true);
  }

  void _refill({required bool preferUnplayed}) {
    final unplayed = preferUnplayed
        ? _pool.where((t) => !SessionHistory.instance.hasPlayed(t)).toList()
        : <TrackModel>[];

    if (unplayed.isNotEmpty) {
      _queue
        ..clear()
        ..addAll(unplayed)
        ..shuffle(_random);
      return;
    }

    AppLogger.instance.info(
      'QUEUE',
      'Все треки пула уже играли в этой сессии — перемешиваем пул повторно',
    );
    _queue
      ..clear()
      ..addAll(_pool)
      ..shuffle(_random);
  }
}
