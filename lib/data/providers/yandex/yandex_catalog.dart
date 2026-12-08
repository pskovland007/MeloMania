import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';
import '../theme_generator.dart';
import 'yandex_auth.dart';
import 'yandex_parser.dart';
import 'yandex_presets.dart';

class YandexCatalog {
  YandexCatalog(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  final YandexAuth _auth;
  final http.Client _client;

  Future<List<PlaylistModel>> getFeaturedCategories({int minTracks = 20}) async {
    if (!_auth.hasToken) return const [];
    final items = List<PlaylistModel>.from(yandexPresetCategories);
    try {
      if (_auth.cachedUid == null) await _auth.verifyAuth();
      final uid = _auth.cachedUid;
      if (uid != null && uid.isNotEmpty) {
        final userPlaylists = await _loadUserPlaylists(uid, minTracks: minTracks);
        items.addAll(userPlaylists.take(6));
      }
    } catch (e) {
      AppLogger.instance.warn('YANDEX', 'Личные плейлисты недоступны: $e');
    }
    return items;
  }

  Future<List<PlaylistModel>> getFreshDiscoveryBatch({
    required int batchIndex,
    int minTracks = 20,
  }) async {
    if (!_auth.hasToken) return const [];
    final seeds = ThemeGenerator.pickBatch(batchIndex, count: 5);
    final results = await Future.wait(
      seeds.map((s) => searchPlaylists(s.query, minTracks: minTracks, pages: 1)),
    );
    final seen = <String>{};
    final fresh = <PlaylistModel>[];
    for (final list in results) {
      for (final item in list.take(3)) {
        if (seen.add(item.id)) fresh.add(item);
      }
    }
    fresh.sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    return fresh.take(14).toList();
  }

  Future<List<PlaylistModel>> searchPlaylists(
    String query, {
    int minTracks = 20,
    int pages = 3,
  }) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty) return const [];

    final pageIndices = List.generate(pages.clamp(1, 4), (i) => i);
    final pageBatches = await Future.wait(
      pageIndices.map((p) => _searchPlaylistsPage(trimmed, p)),
    );

    final seen = <String>{};
    final all = <PlaylistModel>[];
    for (final batch in pageBatches) {
      for (final item in batch) {
        if (seen.add(item.id)) all.add(item);
      }
    }

    final qualified = all.where((p) => p.trackCount >= minTracks).toList();
    final pool = qualified.length >= 6
        ? qualified
        : all.where((p) => p.trackCount >= 8).toList();
    pool.sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    return pool.take(45).toList();
  }

  Future<List<PlaylistModel>> searchArtists(String query, {int limit = 6}) async {
    final trimmed = query.trim();
    if (!_auth.hasToken || trimmed.isEmpty) return const [];
    final uri = Uri.parse('${YandexAuth.apiBase}/search').replace(
      queryParameters: {'type': 'artist', 'text': trimmed, 'page': '0'},
    );
    final data = await _getJson(uri);
    final list = ((data?['result'] as Map<String, dynamic>?)?['artists']
            as Map<String, dynamic>?)?['results'] as List<dynamic>? ??
        const [];
    final artists = <PlaylistModel>[];
    for (final raw in list.whereType<Map<String, dynamic>>()) {
      final id = raw['id']?.toString();
      final name = (raw['name'] as String? ?? '').trim();
      if (id == null || id.isEmpty || name.isEmpty) continue;
      final counts = raw['counts'] as Map<String, dynamic>?;
      final trackCount = (counts?['tracks'] as num?)?.toInt() ?? 0;
      if (trackCount > 0 && trackCount < 6) continue;
      final cover = raw['cover'] as Map<String, dynamic>?;
      final coverUri = (cover?['uri'] as String?) ?? (raw['ogImage'] as String?);
      artists.add(PlaylistModel(
        id: id,
        title: name,
        subtitle: 'Артист • Яндекс Музыка',
        coverUrl: YandexParser.normalizeCover(coverUri),
        trackCount: trackCount,
        popularityScore: trackCount,
        source: MusicSource.yandex,
        kind: PlaylistKind.artist,
      ));
      if (artists.length >= limit) break;
    }
    return artists;
  }

  Future<List<TrackModel>> getPlaylistTracks(
    PlaylistModel playlist, {
    int limit = 60,
  }) async {
    if (!_auth.hasToken) return const [];
    return switch (playlist.kind) {
      PlaylistKind.chart => _loadChartTracks(limit),
      PlaylistKind.wave => _loadWaveTracks(limit),
      PlaylistKind.preset => _loadPresetTracks(playlist, limit),
      PlaylistKind.artist => _loadArtistTracks(playlist.id, limit),
      _ => (playlist.ownerUid != null && playlist.playlistKind != null)
          ? _loadPlaylistByOwner(playlist.ownerUid!, playlist.playlistKind!, limit)
          : Future.value(const <TrackModel>[]),
    };
  }

  Future<List<TrackModel>> _loadArtistTracks(String artistId, int limit) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/artists/$artistId/tracks').replace(
      queryParameters: {'page': '0', 'page-size': '${limit.clamp(20, 80)}'},
    );
    final data = await _getJson(uri);
    final tracks =
        (data?['result'] as Map<String, dynamic>?)?['tracks'] as List<dynamic>? ?? const [];
    return YandexParser.extractTracks(tracks, limit);
  }

  Future<List<PlaylistModel>> _searchPlaylistsPage(String text, int page) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/search').replace(
      queryParameters: {'type': 'playlist', 'text': text, 'page': '$page'},
    );
    final data = await _getJson(uri);
    final list = ((data?['result'] as Map<String, dynamic>?)?['playlists']
            as Map<String, dynamic>?)?['results'] as List<dynamic>? ??
        const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => YandexParser.parsePlaylist(raw, PlaylistKind.search))
        .where((p) => p.ownerUid != null && p.playlistKind != null)
        .toList();
  }

  Future<List<PlaylistModel>> _loadUserPlaylists(
    String uid, {
    required int minTracks,
  }) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/users/$uid/playlists/list');
    final data = await _getJson(uri);
    final list = data?['result'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => YandexParser.parsePlaylist(raw, PlaylistKind.user))
        .where((p) => p.trackCount >= minTracks.clamp(10, 20))
        .toList();
  }

  Future<List<TrackModel>> _loadChartTracks(int limit) async {
    final data = await _getJson(Uri.parse('${YandexAuth.apiBase}/landing3/chart'));
    final tracks = ((data?['result'] as Map<String, dynamic>?)?['chart']
            as Map<String, dynamic>?)?['tracks'] as List<dynamic>? ??
        const [];
    return YandexParser.extractTracks(tracks, limit);
  }

  Future<List<TrackModel>> _loadWaveTracks(int limit) async {
    final collected = <TrackModel>[];
    final seen = <String>{};
    String? queueId;
    final batches = (limit / 5).ceil().clamp(1, 5);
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

  Future<List<TrackModel>> _loadPresetTracks(PlaylistModel preset, int limit) async {
    final query = preset.searchQuery ?? preset.title;
    final found = await searchPlaylists(query, minTracks: 20, pages: 1);
    for (final candidate in found.take(3)) {
      final tracks = await _loadPlaylistByOwner(
        candidate.ownerUid!,
        candidate.playlistKind!,
        limit,
      );
      if (tracks.length >= 6) return tracks;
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

  Future<List<TrackModel>> _loadPlaylistByOwner(String uid, String kind, int limit) async {
    final uri = Uri.parse('${YandexAuth.apiBase}/users/$uid/playlists/$kind');
    final data = await _getJson(uri);
    final rawTracks =
        (data?['result'] as Map<String, dynamic>?)?['tracks'] as List<dynamic>? ?? const [];
    return YandexParser.extractTracks(rawTracks, limit);
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    AppLogger.instance.debug('YANDEX', 'GET $uri');
    try {
      final response = await _client
          .get(uri, headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 14));
      if (response.statusCode != 200) {
        AppLogger.instance.warn('YANDEX', 'HTTP ${response.statusCode} на ${uri.path}');
        return null;
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e, st) {
      AppLogger.instance.error('YANDEX', 'Ошибка запроса ${uri.path}', e, st);
      return null;
    }
  }
}
