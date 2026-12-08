import 'track_model.dart';

enum PlaylistKind { preset, chart, wave, editorial, search, user }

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
}
