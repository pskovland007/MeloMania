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
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String? coverUrl;
  final int durationMs;
  final MusicSource source;

  String get uniqueKey => '${source.name}:$id';

  String get formattedDuration {
    if (durationMs <= 0) return '--:--';
    final totalSeconds = durationMs ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
