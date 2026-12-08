import 'dart:math';
import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../models/playlist_model.dart';
import '../models/track_model.dart';
import 'music_provider.dart';
import 'qobuz/qobuz_provider.dart';
import 'theme_generator.dart';
import 'yandex/yandex_provider.dart';

class ProviderRegistry {
  ProviderRegistry(this.settings)
      : yandex = YandexMusicProvider(settings),
        qobuz = QobuzMusicProvider(settings);

  final SettingsStore settings;
  final YandexMusicProvider yandex;
  final QobuzMusicProvider qobuz;
  final Random _random = Random();

  int _discoveryBatch = 0;

  List<MusicProvider> get activeProviders {
    final list = <MusicProvider>[];
    if (settings.yandexEnabled && yandex.isConfigured) list.add(yandex);
    if (settings.qobuzEnabled && qobuz.isConfigured) list.add(qobuz);
    return list;
  }

  bool get hasAnyConfiguredActiveProvider => activeProviders.isNotEmpty;

  MusicProvider providerFor(MusicSource source) => switch (source) {
        MusicSource.yandex => yandex,
        MusicSource.qobuz => qobuz,
      };

  Future<List<PlaylistModel>> loadCategories() async {
    final providers = activeProviders;
    if (providers.isEmpty) return const [];
    final minTracks = settings.minPlaylistTracks;
    final batches = await Future.wait(
      providers.map((p) => _safeCall(() => p.getFeaturedCategories(minTracks: minTracks), p)),
    );
    return _mergeBatches(batches);
  }

  Future<List<PlaylistModel>> loadFreshCategories() async {
    final providers = activeProviders;
    if (providers.isEmpty) return const [];
    final batchIdx = _discoveryBatch++;
    final minTracks = settings.minPlaylistTracks;
    AppLogger.instance.info('CATALOG', 'Загрузка свежей партии подборок (#${batchIdx + 1})');
    final batches = await Future.wait(
      providers.map((p) => _safeCall(
          () => p.getFreshDiscoveryBatch(batchIndex: batchIdx, minTracks: minTracks), p)),
    );
    final merged = _mergeBatches(batches);
    return merged.isNotEmpty ? merged : loadCategories();
  }

  Future<List<PlaylistModel>> searchPlaylists(String query) async {
    final providers = activeProviders;
    if (providers.isEmpty || query.trim().isEmpty) return const [];
    final minTracks = settings.minPlaylistTracks;
    final batches = await Future.wait(
      providers.map((p) => _safeCall(
          () => p.searchPlaylists(query, minTracks: minTracks, pages: 3), p)),
    );
    return _mergeBatches(batches);
  }

  Future<List<PlaylistModel>> searchArtists(String query, {int limit = 6}) async {
    final providers = activeProviders;
    if (providers.isEmpty || query.trim().isEmpty) return const [];
    final batches = await Future.wait(
      providers.map((p) => _safeCall(() => p.searchArtists(query, limit: limit), p)),
    );
    return _mergeBatches(batches);
  }

  Future<List<PlaylistModel>> searchCatalogAndArtists(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final results = await Future.wait([
      searchArtists(trimmed, limit: 4),
      searchPlaylists(trimmed),
    ]);
    return [...results[0], ...results[1]];
  }

  Future<PlaylistModel?> pickRandomPopularPlaylist() async {
    final providers = activeProviders;
    if (providers.isEmpty) return null;
    final seed = ThemeGenerator.pickRandom();
    final provider = providers[_random.nextInt(providers.length)];
    final found = await _safeCall(
      () => provider.searchPlaylists(seed.query, minTracks: settings.minPlaylistTracks, pages: 1),
      provider,
    );
    if (found.isNotEmpty) {
      return found[_random.nextInt(min(5, found.length))];
    }
    final fallback = await loadCategories();
    return fallback.isNotEmpty ? fallback[_random.nextInt(fallback.length)] : null;
  }

  Future<List<TrackModel>> loadRouletteTracks({int limit = 60}) async {
    final providers = activeProviders;
    if (providers.isEmpty) return const [];
    final seeds = ThemeGenerator.pickRandomDistinct(5);
    final collected = <TrackModel>[];
    final seen = <String>{};

    for (var i = 0; i < seeds.length && collected.length < limit; i++) {
      final provider = providers[i % providers.length];
      final found = await _safeCall(
        () => provider.searchPlaylists(seeds[i].query, minTracks: 20, pages: 1),
        provider,
      );
      if (found.isEmpty) continue;
      final chosen = found[_random.nextInt(min(3, found.length))];
      final tracks = await loadTracks(chosen, limit: 18);
      for (final t in tracks) {
        if (seen.add(t.uniqueKey)) collected.add(t);
      }
    }
    collected.shuffle(_random);
    return collected.take(limit).toList();
  }

  Future<List<TrackModel>> loadTracks(
    PlaylistModel playlist, {
    int limit = 60,
  }) async {
    final provider = providerFor(playlist.source);
    try {
      final tracks = await provider.getPlaylistTracks(playlist, limit: limit);
      AppLogger.instance.info(
        'PROVIDERS',
        'Загружено треков из "${playlist.title}" (${provider.displayName}): ${tracks.length}',
      );
      return tracks;
    } catch (e, st) {
      AppLogger.instance.error('PROVIDERS', 'Сбой загрузки треков "${playlist.title}"', e, st);
      return const [];
    }
  }

  Future<String?> resolveStreamUrl(TrackModel track) async {
    final maxQuality = settings.audioQuality == AudioQualityMode.maximum;
    return providerFor(track.source).getStreamUrl(track, maxQuality: maxQuality);
  }

  Future<List<PlaylistModel>> _safeCall(
    Future<List<PlaylistModel>> Function() action,
    MusicProvider provider,
  ) async {
    try {
      return await action();
    } catch (e, st) {
      AppLogger.instance.error('PROVIDERS', 'Сбой ${provider.displayName}', e, st);
      return const [];
    }
  }

  List<PlaylistModel> _mergeBatches(List<List<PlaylistModel>> batches) {
    if (batches.length == 1) return batches.first;
    final merged = <PlaylistModel>[];
    final maxLen = batches.fold<int>(0, (m, b) => b.length > m ? b.length : m);
    for (var i = 0; i < maxLen; i++) {
      for (final b in batches) {
        if (i < b.length) merged.add(b[i]);
      }
    }
    return merged;
  }
}
