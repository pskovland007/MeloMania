import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../models/playlist_model.dart';
import '../models/track_model.dart';
import 'music_provider.dart';
import 'qobuz/qobuz_provider.dart';
import 'yandex/yandex_provider.dart';

class ProviderRegistry {
  ProviderRegistry(this.settings)
      : yandex = YandexMusicProvider(settings),
        qobuz = QobuzMusicProvider(settings);

  final SettingsStore settings;
  final YandexMusicProvider yandex;
  final QobuzMusicProvider qobuz;

  List<MusicProvider> get activeProviders {
    final list = <MusicProvider>[];
    final mode = settings.sourceMode;
    if ((mode == MusicSourceMode.yandex || mode == MusicSourceMode.both) &&
        yandex.isConfigured) {
      list.add(yandex);
    }
    if ((mode == MusicSourceMode.qobuz || mode == MusicSourceMode.both) &&
        qobuz.isConfigured) {
      list.add(qobuz);
    }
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
    final batches = await Future.wait(
      providers.map((p) async {
        try {
          return await p.getFeaturedCategories();
        } catch (e, st) {
          AppLogger.instance.error('PROVIDERS', 'Сбой каталога ${p.displayName}', e, st);
          return <PlaylistModel>[];
        }
      }),
    );
    return batches.length == 1 ? batches.first : _interleave(batches);
  }

  Future<List<PlaylistModel>> searchPlaylists(String query) async {
    final providers = activeProviders;
    if (providers.isEmpty || query.trim().isEmpty) return const [];
    final batches = await Future.wait(
      providers.map((p) async {
        try {
          return await p.searchPlaylists(query);
        } catch (e, st) {
          AppLogger.instance.error('PROVIDERS', 'Сбой поиска ${p.displayName}', e, st);
          return <PlaylistModel>[];
        }
      }),
    );
    return batches.length == 1 ? batches.first : _interleave(batches);
  }

  Future<List<TrackModel>> loadTracks(
    PlaylistModel playlist, {
    int limit = 50,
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

  List<PlaylistModel> _interleave(List<List<PlaylistModel>> batches) {
    final merged = <PlaylistModel>[];
    var maxLen = 0;
    for (final b in batches) {
      if (b.length > maxLen) maxLen = b.length;
    }
    for (var i = 0; i < maxLen; i++) {
      for (final b in batches) {
        if (i < b.length) merged.add(b[i]);
      }
    }
    return merged;
  }
}
