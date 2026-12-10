import '../../models/artist_cleaner.dart';
import '../../models/playlist_model.dart';
import '../../models/track_model.dart';

class YandexParser {
  YandexParser._();

  static PlaylistModel parsePlaylist(
    Map<String, dynamic> raw,
    PlaylistKind kind,
  ) {
    final owner = raw['owner'] as Map<String, dynamic>?;
    final ownerUid = (owner?['uid'] ?? raw['uid'])?.toString();
    final playlistKind = raw['kind']?.toString();
    final cover = raw['cover'] as Map<String, dynamic>?;
    final coverUri = (raw['ogImage'] as String?) ??
        (cover?['uri'] as String?) ??
        ((cover?['itemsUri'] as List<dynamic>?)?.firstOrNull as String?);
    final likes = (raw['likesCount'] as num?)?.toInt() ?? 0;
    final tracks = (raw['trackCount'] as num?)?.toInt() ?? 0;

    return PlaylistModel(
      id: '${ownerUid ?? '0'}_${playlistKind ?? '0'}',
      title: (raw['title'] as String? ?? 'Плейлист').trim(),
      subtitle: (raw['description'] as String? ?? '').trim(),
      coverUrl: normalizeCover(coverUri),
      trackCount: tracks,
      popularityScore: likes > 0 ? likes : tracks,
      source: MusicSource.yandex,
      kind: kind,
      ownerUid: ownerUid,
      playlistKind: playlistKind,
    );
  }

  static List<TrackModel> extractTracks(List<dynamic> rawList, int limit) {
    final result = <TrackModel>[];
    for (final entry in rawList) {
      if (entry is! Map<String, dynamic>) continue;
      final trackMap = entry['track'] is Map<String, dynamic>
          ? entry['track'] as Map<String, dynamic>
          : entry;
      final parsed = parseTrack(trackMap);
      if (parsed != null) {
        result.add(parsed);
        if (result.length >= limit) break;
      }
    }
    return result;
  }

  static TrackModel? parseTrack(Map<String, dynamic> raw) {
    if (raw['available'] == false) return null;
    final id = raw['id']?.toString();
    final rawTitle = (raw['title'] as String? ?? '').trim();
    if (id == null || id.isEmpty || rawTitle.isEmpty) return null;

    final artistsRaw = raw['artists'] as List<dynamic>? ?? const [];
    final nonVarious = artistsRaw
        .whereType<Map<String, dynamic>>()
        .where((a) => a['various'] != true)
        .map((a) => (a['name'] as String? ?? '').trim())
        .where((n) => n.isNotEmpty && !ArtistCleaner.isGenericCompilationArtist(n))
        .toList();
    final allNames = artistsRaw
        .whereType<Map<String, dynamic>>()
        .map((a) => (a['name'] as String? ?? '').trim())
        .where((n) => n.isNotEmpty)
        .toList();

    final albums = raw['albums'] as List<dynamic>? ?? const [];
    final firstAlbum = albums.whereType<Map<String, dynamic>>().firstOrNull;
    final albumTitle = (firstAlbum?['title'] as String? ?? '').trim();
    final coverUri = (raw['coverUri'] as String?) ??
        (raw['ogImage'] as String?) ??
        (firstAlbum?['coverUri'] as String?);

    final resolved = ArtistCleaner.normalizeTrackMeta(
      rawTitle: rawTitle,
      albumTitle: albumTitle,
      artistCandidates: [
        if (nonVarious.isNotEmpty) nonVarious.join(', '),
        if (allNames.isNotEmpty) allNames.join(', '),
      ],
    );

    return TrackModel(
      id: id,
      title: resolved.title,
      artist: resolved.artist,
      album: albumTitle,
      coverUrl: normalizeCover(coverUri),
      durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
      source: MusicSource.yandex,
      releaseYear: _parseYear(firstAlbum, raw),
    );
  }

  static int? _parseYear(Map<String, dynamic>? album, Map<String, dynamic> track) {
    final direct = (album?['year'] as num?)?.toInt() ?? (track['year'] as num?)?.toInt();
    if (direct != null && direct >= 1950 && direct <= 2030) return direct;
    final dateStr =
        (album?['releaseDate'] as String?) ?? (track['releaseDate'] as String?);
    if (dateStr != null && dateStr.length >= 4) {
      final y = int.tryParse(dateStr.substring(0, 4));
      if (y != null && y >= 1950 && y <= 2030) return y;
    }
    return null;
  }

  static String? normalizeCover(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var url = raw.trim().replaceAll('%%', '600x600');
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    return url;
  }
}
