import '../../../core/network/shared_http_client.dart';
import '../../../core/storage/settings_store.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import '../music_provider.dart';
import 'yandex_auth.dart';
import 'yandex_catalog.dart';
import 'yandex_stream.dart';

class YandexMusicProvider implements MusicProvider {
  YandexMusicProvider(SettingsStore settings) {
    final client = SharedHttpClient.instance;
    auth = YandexAuth(settings, client: client);
    catalog = YandexCatalog(auth, client: client);
    stream = YandexStream(auth, client: client);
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
  Future<List<PlaylistModel>> getFeaturedCategories({int minTracks = 20}) =>
      catalog.getFeaturedCategories(minTracks: minTracks);

  @override
  Future<List<PlaylistModel>> getFreshDiscoveryBatch({
    required int batchIndex,
    int minTracks = 20,
  }) =>
      catalog.getFreshDiscoveryBatch(batchIndex: batchIndex, minTracks: minTracks);

  @override
  Future<List<PlaylistModel>> searchPlaylists(
    String query, {
    int minTracks = 20,
    int pages = 3,
  }) =>
      catalog.searchPlaylists(query, minTracks: minTracks, pages: pages);

  @override
  Future<List<PlaylistModel>> searchArtists(String query, {int limit = 6}) =>
      catalog.searchArtists(query, limit: limit);

  @override
  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 60,
  }) =>
      catalog.getPlaylistTracks(playlist, limit: limit);

  @override
  Future<String?> getStreamUrl(TrackModel track, {bool maxQuality = false}) =>
      stream.getStreamUrl(track, maxQuality: maxQuality);
}
