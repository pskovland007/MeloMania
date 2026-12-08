import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import 'qobuz_auth.dart';

class QobuzCatalog {
  QobuzCatalog(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  final QobuzAuth _auth;
  final http.Client _client;

  Future<List<PlaylistModel>> getFeaturedCategories() async {
    if (!_auth.hasToken || !await _auth.ensureAppCredentials()) return const [];
    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/getFeatured').replace(
      queryParameters: {'type': 'editor-picks', 'limit': '16'},
    );
    final data = await _getJson(uri);
    final items = (data?['playlists'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((raw) => _parsePlaylist(raw, PlaylistKind.editorial))
        .where((p) => p.trackCount > 0)
        .toList();
  }

  Future<List<PlaylistModel>> searchPlaylists(String query) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty || !await _auth.ensureAppCredentials()) {
      return const [];
    }
    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/search').replace(
      queryParameters: {'query': trimmed, 'limit': '16'},
    );
    final data = await _getJson(uri);
    final items = (data?['playlists'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((raw) => _parsePlaylist(raw, PlaylistKind.search))
        .where((p) => p.trackCount > 0)
        .toList();
  }

  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 50,
  }) async {
    if (!_auth.hasToken || !await _auth.ensureAppCredentials()) return const [];
    final uri = Uri.parse('${QobuzAuth.apiBase}/playlist/get').replace(
      queryParameters: {'playlist_id': playlist.id, 'extra': 'tracks', 'limit': '$limit'},
    );
    final data = await _getJson(uri);
    final items = (data?['tracks'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        const [];
    final tracks = <TrackModel>[];
    for (final raw in items.whereType<Map<String, dynamic>>()) {
      final parsed = _parseTrack(raw);
      if (parsed != null) tracks.add(parsed);
    }
    return tracks;
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final logger = AppLogger.instance;
    logger.debug('QOBUZ', 'GET $uri');
    try {
      final resp = await _client
          .get(uri, headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) {
        logger.warn('QOBUZ', 'HTTP ${resp.statusCode} на ${uri.path}');
        return null;
      }
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (e, st) {
      logger.error('QOBUZ', 'Ошибка запроса ${uri.path}', e, st);
      return null;
    }
  }

  PlaylistModel _parsePlaylist(Map<String, dynamic> raw, PlaylistKind kind) {
    final images = raw['images300'] as List<dynamic>? ??
        raw['images150'] as List<dynamic>? ??
        raw['images'] as List<dynamic>? ??
        const [];
    final cover = (raw['image_rectangle_mini'] as List<dynamic>?)?.firstOrNull
            as String? ??
        images.whereType<String>().firstOrNull;
    final owner = (raw['owner'] as Map<String, dynamic>?)?['name'] as String?;
    final rawDesc = (raw['description'] as String? ?? '')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .trim();

    return PlaylistModel(
      id: raw['id']?.toString() ?? '',
      title: (raw['name'] as String? ?? 'Плейлист Qobuz').trim(),
      subtitle: rawDesc.isNotEmpty ? rawDesc : (owner ?? 'Qobuz Editorial'),
      coverUrl: cover,
      trackCount: (raw['tracks_count'] as num?)?.toInt() ?? 0,
      source: MusicSource.qobuz,
      kind: kind,
    );
  }

  TrackModel? _parseTrack(Map<String, dynamic> raw) {
    if (raw['streamable'] == false) return null;
    final id = raw['id']?.toString();
    final title = (raw['title'] as String? ?? '').trim();
    if (id == null || id.isEmpty || title.isEmpty) return null;

    final performer = raw['performer'] as Map<String, dynamic>?;
    final album = raw['album'] as Map<String, dynamic>?;
    final albumArtist = album?['artist'] as Map<String, dynamic>?;
    final image = album?['image'] as Map<String, dynamic>?;
    final artistName = (performer?['name'] as String?)?.trim() ??
        (albumArtist?['name'] as String?)?.trim() ??
        'Unknown Artist';

    return TrackModel(
      id: id,
      title: title,
      artist: artistName,
      album: (album?['title'] as String? ?? '').trim(),
      coverUrl: (image?['large'] as String?) ?? (image?['small'] as String?),
      durationMs: ((raw['duration'] as num?)?.toInt() ?? 0) * 1000,
      source: MusicSource.qobuz,
    );
  }
}
