import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/artist_cleaner.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import 'qobuz_auth.dart';

class QobuzCatalog {
  QobuzCatalog(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  static const _featuredTypes = ['editor-picks', 'recent-releases', 'most-streamed'];

  final QobuzAuth _auth;
  final http.Client _client;

  Future<List<PlaylistModel>> getFeaturedCategories({int minTracks = 20}) =>
      getFreshDiscoveryBatch(batchIndex: 0, minTracks: minTracks);

  Future<List<PlaylistModel>> getFreshDiscoveryBatch({
    required int batchIndex,
    int minTracks = 20,
  }) async {
    if (!_auth.hasToken || !await _auth.ensureAppCredentials()) return const [];
    final type = _featuredTypes[batchIndex % _featuredTypes.length];
    final offset = (batchIndex ~/ _featuredTypes.length) * 16;

    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/getFeatured').replace(
      queryParameters: {'type': type, 'limit': '24', 'offset': '$offset'},
    );
    final data = await _getJson(uri);
    final items = (data?['playlists'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    final parsed = items
        .whereType<Map<String, dynamic>>()
        .map((raw) => _parsePlaylist(raw, PlaylistKind.editorial))
        .toList();
    return _filterAndSort(parsed, minTracks: minTracks, maxCount: 16);
  }

  Future<List<PlaylistModel>> searchPlaylists(
    String query, {
    int minTracks = 20,
    int pages = 3,
  }) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty || !await _auth.ensureAppCredentials()) {
      return const [];
    }
    final offsets = List.generate(pages.clamp(1, 3), (i) => i * 20);
    final batches = await Future.wait(
      offsets.map((offset) => _searchPage(trimmed, offset)),
    );
    final seen = <String>{};
    final all = <PlaylistModel>[];
    for (final b in batches) {
      for (final p in b) {
        if (seen.add(p.id)) all.add(p);
      }
    }
    return _filterAndSort(all, minTracks: minTracks, maxCount: 45);
  }

  Future<List<PlaylistModel>> searchArtists(String query, {int limit = 6}) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty || !await _auth.ensureAppCredentials()) {
      return const [];
    }
    final uri = Uri.parse('${QobuzAuth.apiBase}/artist/search').replace(
      queryParameters: {'query': trimmed, 'limit': '$limit'},
    );
    final data = await _getJson(uri);
    final items = (data?['artists'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    final result = <PlaylistModel>[];
    for (final raw in items.whereType<Map<String, dynamic>>()) {
      final id = raw['id']?.toString();
      final name = (raw['name'] as String? ?? '').trim();
      if (id == null || id.isEmpty || name.isEmpty) continue;
      final image = raw['image'] as Map<String, dynamic>?;
      final cover = (image?['extralarge'] as String?) ??
          (image?['large'] as String?) ??
          (image?['medium'] as String?) ??
          (image?['small'] as String?);
      final albums = (raw['albums_count'] as num?)?.toInt() ?? 0;
      result.add(PlaylistModel(
        id: id,
        title: name,
        subtitle: 'Артист • Qobuz',
        coverUrl: cover,
        trackCount: albums > 0 ? albums * 8 : 30,
        popularityScore: albums,
        source: MusicSource.qobuz,
        kind: PlaylistKind.artist,
      ));
    }
    return result;
  }

  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 60,
  }) async {
    if (!_auth.hasToken || !await _auth.ensureAppCredentials()) return const [];
    if (playlist.kind == PlaylistKind.artist) {
      return _loadArtistTracks(playlist, limit);
    }
    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/get').replace(
      queryParameters: {'playlist_id': playlist.id, 'extra': 'tracks', 'limit': '$limit'},
    );
    final data = await _getJson(uri);
    final items =
        (data?['tracks'] as Map<String, dynamic>?)?['items'] as List<dynamic>? ?? const [];
    final tracks = <TrackModel>[];
    for (final raw in items.whereType<Map<String, dynamic>>()) {
      final parsed = _parseTrack(raw);
      if (parsed != null) tracks.add(parsed);
    }
    return tracks;
  }

  Future<List<TrackModel>> _loadArtistTracks(PlaylistModel artist, int limit) async {
    final uri = Uri.parse('${QobuzAuth.apiBase}/artist/get').replace(
      queryParameters: {
        'artist_id': artist.id,
        'extra': 'tracks',
        'limit': '${limit.clamp(20, 60)}',
      },
    );
    final data = await _getJson(uri);
    final items =
        (data?['tracks'] as Map<String, dynamic>?)?['items'] as List<dynamic>? ?? const [];
    final tracks = <TrackModel>[];
    for (final raw in items.whereType<Map<String, dynamic>>()) {
      final parsed = _parseTrack(raw);
      if (parsed != null) tracks.add(parsed);
    }
    if (tracks.length >= 6) return tracks;

    final fallbackUri = Uri.parse('${QobuzAuth.apiBase}/track/search').replace(
      queryParameters: {'query': artist.title, 'limit': '${limit.clamp(20, 50)}'},
    );
    final fbData = await _getJson(fallbackUri);
    final fbItems =
        (fbData?['tracks'] as Map<String, dynamic>?)?['items'] as List<dynamic>? ?? const [];
    for (final raw in fbItems.whereType<Map<String, dynamic>>()) {
      final parsed = _parseTrack(raw);
      if (parsed != null && !tracks.any((t) => t.id == parsed.id)) {
        tracks.add(parsed);
      }
    }
    return tracks.take(limit).toList();
  }

  Future<List<PlaylistModel>> _searchPage(String query, int offset) async {
    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/search').replace(
      queryParameters: {'query': query, 'limit': '20', 'offset': '$offset'},
    );
    final data = await _getJson(uri);
    final items = (data?['playlists'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((raw) => _parsePlaylist(raw, PlaylistKind.search))
        .toList();
  }

  List<PlaylistModel> _filterAndSort(
    List<PlaylistModel> items, {
    required int minTracks,
    required int maxCount,
  }) {
    final qualified = items.where((p) => p.trackCount >= minTracks).toList();
    final pool = qualified.length >= 6
        ? qualified
        : items.where((p) => p.trackCount >= 8).toList();
    pool.sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    return pool.take(maxCount).toList();
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    AppLogger.instance.debug('QOBUZ', 'GET $uri');
    try {
      final resp = await _client
          .get(uri, headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) {
        AppLogger.instance.warn('QOBUZ', 'HTTP ${resp.statusCode} на ${uri.path}');
        return null;
      }
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (e, st) {
      AppLogger.instance.error('QOBUZ', 'Ошибка запроса ${uri.path}', e, st);
      return null;
    }
  }

  String? _pickBestCover(Map<String, dynamic> raw) {
    for (final key in const [
      'image_rectangle',
      'images',
      'images300',
      'images150',
      'image_rectangle_mini',
    ]) {
      final v = raw[key];
      if (v is List) {
        for (final item in v) {
          if (item is String && item.trim().isNotEmpty) return item.trim();
        }
      } else if (v is String && v.trim().isNotEmpty) {
        return v.trim();
      }
    }
    return null;
  }

  PlaylistModel _parsePlaylist(Map<String, dynamic> raw, PlaylistKind kind) {
    final cover = _pickBestCover(raw);
    final owner = (raw['owner'] as Map<String, dynamic>?)?['name'] as String?;
    final rawDesc = (raw['description'] as String? ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .trim();
    final tracks = (raw['tracks_count'] as num?)?.toInt() ?? 0;
    final users = (raw['users_count'] as num?)?.toInt() ?? 0;

    return PlaylistModel(
      id: raw['id']?.toString() ?? '',
      title: (raw['name'] as String? ?? 'Плейлист Qobuz').trim(),
      subtitle: rawDesc.isNotEmpty ? rawDesc : (owner ?? 'Qobuz Editorial'),
      coverUrl: cover,
      trackCount: tracks,
      popularityScore: users > 0 ? users : tracks,
      source: MusicSource.qobuz,
      kind: kind,
    );
  }

  TrackModel? _parseTrack(Map<String, dynamic> raw) {
    if (raw['streamable'] == false) return null;
    final id = raw['id']?.toString();
    final rawTitle = (raw['title'] as String? ?? '').trim();
    if (id == null || id.isEmpty || rawTitle.isEmpty) return null;

    final performer = raw['performer'] as Map<String, dynamic>?;
    final performersStr = raw['performers'] as String?;
    final album = raw['album'] as Map<String, dynamic>?;
    final albumArtist = album?['artist'] as Map<String, dynamic>?;
    final image = album?['image'] as Map<String, dynamic>?;
    final albumTitle = (album?['title'] as String? ?? '').trim();

    final resolved = ArtistCleaner.normalizeTrackMeta(
      rawTitle: rawTitle,
      albumTitle: albumTitle,
      artistCandidates: [
        performer?['name'] as String?,
        ArtistCleaner.extractFromQobuzPerformers(performersStr),
        albumArtist?['name'] as String?,
      ],
    );

    return TrackModel(
      id: id,
      title: resolved.title,
      artist: resolved.artist,
      album: albumTitle,
      coverUrl: (image?['large'] as String?) ?? (image?['small'] as String?),
      durationMs: ((raw['duration'] as num?)?.toInt() ?? 0) * 1000,
      source: MusicSource.qobuz,
      releaseYear: _parseYear(album, raw),
    );
  }

  int? _parseYear(Map<String, dynamic>? album, Map<String, dynamic> track) {
    final orig = (album?['release_date_original'] as String?) ??
        (track['release_date_original'] as String?);
    if (orig != null && orig.length >= 4) {
      final y = int.tryParse(orig.substring(0, 4));
      if (y != null && y >= 1950 && y <= 2030) return y;
    }
    final ts = (album?['released_at'] as num?)?.toInt() ??
        (track['release_date_download'] as num?)?.toInt();
    if (ts != null && ts > 0) {
      final y = DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true).year;
      if (y >= 1950 && y <= 2030) return y;
    }
    return null;
  }
}
