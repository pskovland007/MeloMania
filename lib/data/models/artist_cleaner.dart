class ResolvedTrackMeta {
  const ResolvedTrackMeta({required this.title, required this.artist});
  final String title;
  final String artist;
}

class ArtistCleaner {
  ArtistCleaner._();

  static final RegExp _genericPattern = RegExp(
    r'^(various(\s+artists?)?|va|v\.a\.|сборник|разные\s+исполнители|неизвестный\s+артист|'
    r'unknown(\s+artist)?|compilation|soundtrack|original\s+soundtrack|ost|'
    r'best\s+of\b.*|top\s+\d+\b.*|hits\s+of\b.*|ultimate\s+.*|greatest\s+hits.*|'
    r'classic\s+hits.*|eurodance\s+hits.*|90s\s+.*|80s\s+.*|2000s\s+.*|party\s+hits.*|'
    r'club\s+hits.*|dance\s+hits.*|summer\s+hits.*|workout\s+.*|chillout\s+.*)$',
    caseSensitive: false,
  );

  static bool isGenericCompilationArtist(String raw) {
    final s = raw.trim();
    if (s.isEmpty || s.length <= 1) return true;
    return _genericPattern.hasMatch(s);
  }

  /// Достаёт реальных MainArtist / FeaturedArtist из строки Qobuz `performers`
  /// Формат Qobuz: "Snap!, MainArtist - Turbo B, FeaturedArtist - ..."
  static String? extractFromQobuzPerformers(String? rawPerformers) {
    if (rawPerformers == null || rawPerformers.trim().isEmpty) return null;
    final parts = rawPerformers.split(' - ');
    final mainArtists = <String>[];
    final featured = <String>[];

    for (final segment in parts) {
      final tokens = segment.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      if (tokens.length < 2) continue;
      final name = tokens.first;
      if (isGenericCompilationArtist(name)) continue;
      final roles = tokens.skip(1).map((r) => r.toLowerCase()).toList();
      final isMain = roles.any(
        (r) => r.contains('mainartist') || r.contains('main artist') || r == 'performer',
      );
      final isFeat = roles.any((r) => r.contains('featuredartist') || r.contains('featured'));
      if (isMain && !mainArtists.contains(name)) {
        mainArtists.add(name);
      } else if (isFeat && !featured.contains(name)) {
        featured.add(name);
      }
    }

    if (mainArtists.isNotEmpty) {
      return [...mainArtists.take(2), ...featured.take(1)].join(', ');
    }
    if (featured.isNotEmpty) return featured.take(2).join(', ');
    return null;
  }

  /// Если артист пустой или это название сборника, пробует разделить "Artist - Title"
  static ResolvedTrackMeta normalizeTrackMeta({
    required String rawTitle,
    required List<String?> artistCandidates,
    String? albumTitle,
  }) {
    final cleanTitle = rawTitle.trim();
    final albumLower = (albumTitle ?? '').trim().toLowerCase();

    String? bestArtist;
    for (final cand in artistCandidates) {
      final c = (cand ?? '').trim();
      if (c.isEmpty) continue;
      if (isGenericCompilationArtist(c)) continue;
      if (albumLower.isNotEmpty && c.toLowerCase() == albumLower && c.length > 14) {
        continue;
      }
      bestArtist = c;
      break;
    }

    if (bestArtist != null) {
      return ResolvedTrackMeta(title: cleanTitle, artist: bestArtist);
    }

    // Попытка вытащить исполнителя из заголовка "Исполнитель - Песня"
    final dashMatch = RegExp(r'^(.+?)\s+[-–—]\s+(.+)$').firstMatch(cleanTitle);
    if (dashMatch != null) {
      final left = dashMatch.group(1)!.trim();
      final right = dashMatch.group(2)!.trim();
      if (left.length >= 2 &&
          right.length >= 2 &&
          !isGenericCompilationArtist(left)) {
        return ResolvedTrackMeta(title: right, artist: left);
      }
    }

    // Фоллбэк: возвращаем первый непустой кандидат (позже TrackQueue понизит/отсеет его)
    for (final cand in artistCandidates) {
      final c = (cand ?? '').trim();
      if (c.isNotEmpty) return ResolvedTrackMeta(title: cleanTitle, artist: c);
    }
    return ResolvedTrackMeta(title: cleanTitle, artist: 'Неизвестный артист');
  }
}
