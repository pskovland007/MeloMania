import '../../../core/network/shared_http_client.dart';
import '../../../core/storage/settings_store.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import '../music_provider.dart';
import 'qobuz_auth.dart';
import 'qobuz_catalog.dart';
import 'qobuz_stream.dart';

class QobuzMusicProvider implements MusicProvider {
  QobuzMusicProvider(SettingsStore settings) {
    final client = SharedHttpClient.instance;
    auth = QobuzAuth(settings, client: client);
    catalog = QobuzCatalog(auth, client: client);
    stream = QobuzStream(auth, client: client);
  }

  late final QobuzAuth auth;
  late final QobuzCatalog catalog;
  late final QobuzStream stream;

  @override
  MusicSource get source => MusicSource.qobuz;

  @override
  String get displayName => 'Qobuz';

  @override
  bool get isConfigured => auth.hasToken;

  @override
  Future<AuthCheckResult> verifyAuth() => auth.verifyAuth();

  Future<AuthCheckResult> loginWithCredentials(String email, String password) =>
      auth.loginWithCredentials(email, password);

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
