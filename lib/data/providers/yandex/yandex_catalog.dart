import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import 'yandex_auth.dart';
import 'yandex_parser.dart';
import 'yandex_presets.dart';

class YandexCatalog {
  YandexCatalog(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  final YandexAuth _auth;
  final http.Client _client;

  Future<List<PlaylistModel>> getFeaturedCategories() async {
    if (!_auth.hasToken) return const [];
    final items = List<PlaylistModel>.from(yandexPresetCategories);
    try {
      if (_auth.cachedUid == null) await _auth.verifyAuth();
      final uid = _auth.cachedUid;
      if (uid != null && uid.isNotEmpty) {
        final userPlaylists = await _loadUserPlaylists(uid);
        items.addAll(userPlaylists.take(6));
      }
    } catch (e) {
      AppLogger.instance.warn('YANDEX', 'Не удалось загрузить личные плейлисты: $e');
    }
    return items;
  }

  Future<List<PlaylistModel>> searchPlaylists(String query) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty) return const [];

    final uri = Uri.parse('${YandexAuth.apiBase}/search').replace(
      queryParameters: {'type': 'playlist', 'text': trimmed, 'page': '0'},
    );
    final data = await _getJson(uri);
    final list = ((data?['result'] as Map<String, dynamic>?)?['playlists']
            as Map<String, dynamic>?)?['results'] as List<dynamic>? ??
        const [];

    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => YandexParser.parsePlaylist(raw, PlaylistKind.search))
        .where((p) => p.ownerUid != null && p.playlistKind != null)
        .take(15)
        .toList();
  }

  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 50,
  }) async {
    if (!_auth.hasToken) return const [];
    switch (playlist.kind) {
      case PlaylistKind.chart:
        return _loadChartTracks(limit);
      case PlaylistKind.wave:
        return _loadWaveTracks(limit);
      case PlaylistKind.preset:
        return _loadPresetTracks(playlist, limit);
      case PlaylistKind.editorial:
      case PlaylistKind.search:
      case PlaylistKind.user:
        if (playlist.ownerUid == null || playlist.playlistKind == null) {
          return const [];
        }
        return _loadPlaylistByOwner(playlist.ownerUid!, playlist.playlistKind!, limit);
    }
  }

  Future<List<PlaylistModel>> _loadUserPlaylists(String uid) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/users/$uid/playlists/list');
    final data = await _getJson(uri);
    final list = data?['result'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => YandexParser.parsePlaylist(raw, PlaylistKind.user))
        .where((p) => p.trackCount > 0)
        .toList();
  }

  Future<List<TrackModel>> _loadChartTracks(int limit) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/landing3/chart');
    final data = await _getJson(uri);
    final tracks = ((data?['result'] as Map<String, dynamic>?)?['chart']
            as Map<String, dynamic>?)?['tracks'] as List<dynamic>? ??
        const [];
    return YandexParser.extractTracks(tracks, limit);
  }

  Future<List<TrackModel>> _loadWaveTracks(int limit) async {
    final collected = <TrackModel>[];
    final seen = <String>{};
    String? queueId;
    final batches = (limit / 5).ceil().clamp(1, 4);

    for (var i = 0; i < batches && collected.length < limit; i++) {
      final params = <String, String>{'settings2': 'true'};
      if (queueId != null) params['queue'] = queueId;
      final uri = Uri.parse(
        '${YandexAuth.apiBase}/rotor/station/user:onyourwave/tracks',
      ).replace(queryParameters: params);
      final data = await _getJson(uri);
      final seq = (data?['result'] as Map<String, dynamic>?)?['sequence']
              as List<dynamic>? ??
          const [];
      if (seq.isEmpty) break;
      for (final item in seq.whereType<Map<String, dynamic>>()) {
        final track = YandexParser.parseTrack(
          item['track'] as Map<String, dynamic>? ?? item,
        );
        if (track != null && seen.add(track.id)) {
          collected.add(track);
          queueId = track.id;
        }
      }
    }
    return collected.take(limit).toList();
  }

  Future<List<TrackModel>> _loadPresetTracks(
    PlaylistModel preset,
    int limit,
  ) async {
    final query = preset.searchQuery ?? preset.title;
    final found = await searchPlaylists(query);
    if (found.isNotEmpty) {
      found.sort((a, b) => b.trackCount.compareTo(a.trackCount));
      for (final candidate in found.take(3)) {
        final tracks = await _loadPlaylistByOwner(
          candidate.ownerUid!,
          candidate.playlistKind!,
          limit,
        );
        if (tracks.length >= 4) return tracks;
      }
    }
    final uri = Uri.parse('${YandexAuth.apiBase}/search').replace(
      queryParameters: {'type': 'track', 'text': query, 'page': '0'},
    );
    final data = await _getJson(uri);
    final rawTracks = ((data?['result'] as Map<String, dynamic>?)?['tracks']
            as Map<String, dynamic>?)?['results'] as List<dynamic>? ??
        const [];
    return YandexParser.extractTracks(rawTracks, limit);
  }

  Future<List<TrackModel>> _loadPlaylistByOwner(
    String uid,
    String kind,
    int limit,
  ) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/users/$uid/playlists/$kind');
    final data = await _getJson(uri);
    final rawTracks = (data?['result'] as Map<String, dynamic>?)?['tracks']
            as List<dynamic>? ??
        const [];
    return YandexParser.extractTracks(rawTracks, limit);
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final logger = AppLogger.instance;
    logger.debug('YANDEX', 'GET $uri');
    try {
      final response = await _client
          .get(uri, headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 14));
      if (response.statusCode != 200) {
        logger.warn('YANDEX', 'HTTP ${response.statusCode} на ${uri.path}');
        return null;
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e, st) {
      logger.error('YANDEX', 'Ошибка запроса ${uri.path}', e, st);
      return null;
    }
  }
}
