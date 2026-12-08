import '../../../core/storage/settings_store.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import '../music_provider.dart';
import 'qobuz_auth.dart';
import 'qobuz_catalog.dart';
import 'qobuz_stream.dart';

class QobuzMusicProvider implements MusicProvider {
  QobuzMusicProvider(SettingsStore settings) {
    auth = QobuzAuth(settings);
    catalog = QobuzCatalog(auth);
    stream = QobuzStream(auth);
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
