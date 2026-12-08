import '../../../core/storage/settings_store.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import '../music_provider.dart';
import 'yandex_auth.dart';
import 'yandex_catalog.dart';
import 'yandex_stream.dart';

class YandexMusicProvider implements MusicProvider {
  YandexMusicProvider(SettingsStore settings) {
    auth = YandexAuth(settings);
    catalog = YandexCatalog(auth);
    stream = YandexStream(auth);
  }

  late final YandexAuth auth;
  late final YandexCatalog catalog;
  late final YandexStream stream;

  @override
  MusicSource get source => MusicSource.yandex;

  @override
  String get displayName => 'Яндекс Музыка';

  @override
  bool get isConfigured => auth.hasToken;

  @override
  Future<AuthCheckResult> verifyAuth() => auth.verifyAuth();

  @override
  Future<List<PlaylistModel>> getFeaturedCategories() =>
      catalog.getFeaturedCategories();

  @override
  Future<List<PlaylistModel>> searchPlaylists(String query) =>
      catalog.searchPlaylists(query);

  @override
  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 50,
  }) =>
      catalog.getPlaylistTracks(playlist, limit: limit);

  @override
  Future<String?> getStreamUrl(
    TrackModel track, {
    bool maxQuality = false,
  }) =>
      stream.getStreamUrl(track, maxQuality: maxQuality);
}
