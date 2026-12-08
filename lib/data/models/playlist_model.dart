import 'track_model.dart';

enum PlaylistKind { preset, chart, wave, editorial, search, user, artist }

class PlaylistModel {
  const PlaylistModel({
    required this.id,
    required this.title,
    required this.source,
    required this.kind,
    this.subtitle = '',
    this.coverUrl,
    this.trackCount = 0,
    this.popularityScore = 0,
    this.ownerUid,
    this.playlistKind,
    this.searchQuery,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? coverUrl;
  final int trackCount;
  final int popularityScore;
  final MusicSource source;
  final PlaylistKind kind;
  final String? ownerUid;
  final String? playlistKind;
  final String? searchQuery;

  String get uniqueKey => '${source.name}:${kind.name}:$id';
  bool get isSpecial => kind == PlaylistKind.chart || kind == PlaylistKind.wave;
  bool get isArtist => kind == PlaylistKind.artist;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'coverUrl': coverUrl,
        'trackCount': trackCount,
        'popularityScore': popularityScore,
        'source': source.name,
        'kind': kind.name,
        'ownerUid': ownerUid,
        'playlistKind': playlistKind,
        'searchQuery': searchQuery,
      };

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      coverUrl: json['coverUrl'] as String?,
      trackCount: (json['trackCount'] as num?)?.toInt() ?? 0,
      popularityScore: (json['popularityScore'] as num?)?.toInt() ?? 0,
      source: MusicSource.values.firstWhere(
        (e) => e.name == (json['source'] as String? ?? 'yandex'),
        orElse: () => MusicSource.yandex,
      ),
      kind: PlaylistKind.values.firstWhere(
        (e) => e.name == (json['kind'] as String? ?? 'search'),
        orElse: () => PlaylistKind.search,
      ),
      ownerUid: json['ownerUid'] as String?,
      playlistKind: json['playlistKind'] as String?,
      searchQuery: json['searchQuery'] as String?,
    );
  }
}
