import '../models/playlist_model.dart';
import '../models/track_model.dart';

class AuthCheckResult {
  const AuthCheckResult({
    required this.isValid,
    required this.message,
    this.accountName,
  });

  final bool isValid;
  final String message;
  final String? accountName;
}

abstract class MusicProvider {
  MusicSource get source;
  String get displayName;
  bool get isConfigured;

  Future<AuthCheckResult> verifyAuth();

  Future<List<PlaylistModel>> getFeaturedCategories({int minTracks = 20});

  Future<List<PlaylistModel>> getFreshDiscoveryBatch({
    required int batchIndex,
    int minTracks = 20,
  });

  Future<List<PlaylistModel>> searchPlaylists(
    String query, {
    int minTracks = 20,
    int pages = 3,
  });

  Future<List<PlaylistModel>> searchArtists(String query, {int limit = 6});

  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 60,
  });

  Future<String?> getStreamUrl(
    TrackModel track, {
    bool maxQuality = false,
  });
}
