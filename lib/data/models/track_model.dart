enum MusicSource {
  yandex,
  qobuz;

  String get displayName => switch (this) {
        MusicSource.yandex => 'Яндекс Музыка',
        MusicSource.qobuz => 'Qobuz',
      };

  String get shortBadge => switch (this) {
        MusicSource.yandex => 'Яндекс',
        MusicSource.qobuz => 'Qobuz',
      };
}

class TrackModel {
  const TrackModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.source,
    this.album = '',
    this.coverUrl,
    this.releaseYear,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String? coverUrl;
  final int durationMs;
  final MusicSource source;
  final int? releaseYear;

  String get uniqueKey => '${source.name}:$id';
  bool get hasValidYear =>
      releaseYear != null && releaseYear! >= 1950 && releaseYear! <= 2030;

  String get formattedDuration {
    if (durationMs <= 0) return '--:--';
    final totalSeconds = durationMs ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'coverUrl': coverUrl,
        'durationMs': durationMs,
        'source': source.name,
        'releaseYear': releaseYear,
      };

  factory TrackModel.fromJson(Map<String, dynamic> json) {
    final srcName = json['source'] as String? ?? 'yandex';
    return TrackModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      album: json['album'] as String? ?? '',
      coverUrl: json['coverUrl'] as String?,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      source: MusicSource.values.firstWhere(
        (e) => e.name == srcName,
        orElse: () => MusicSource.yandex,
      ),
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
    );
  }
}
