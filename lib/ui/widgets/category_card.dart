import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.playlist,
    required this.onTap,
    this.selected = false,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onPreviewTracks,
  });

  final PlaylistModel playlist;
  final VoidCallback onTap;
  final bool selected;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onPreviewTracks;

  IconData _fallbackIcon() => switch (playlist.kind) {
        PlaylistKind.chart => Icons.trending_up_rounded,
        PlaylistKind.wave => Icons.waves_rounded,
        PlaylistKind.editorial => Icons.auto_awesome_rounded,
        PlaylistKind.user => Icons.favorite_rounded,
        PlaylistKind.artist => Icons.person_rounded,
        PlaylistKind.search => Icons.album_rounded,
        PlaylistKind.preset => Icons.music_note_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final isYandex = playlist.source == MusicSource.yandex;
    final brandPrimary = isYandex ? const Color(0xFFFFB800) : const Color(0xFF38BDF8);
    final brandSecondary = isYandex ? const Color(0xFFFF6B35) : const Color(0xFF2563EB);
    final radius = BorderRadius.circular(t.cardRadius);

    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            colors: [
              brandPrimary.withValues(alpha: selected ? 0.22 : 0.11),
              t.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: selected ? brandPrimary : brandPrimary.withValues(alpha: 0.34),
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: brandPrimary.withValues(alpha: 0.26),
                    blurRadius: 18,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [brandPrimary, brandSecondary]),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 8, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CoverThumb(
                            url: playlist.coverUrl,
                            icon: _fallbackIcon(),
                            c1: brandPrimary,
                            c2: brandSecondary,
                            circular: playlist.isArtist,
                          ),
                          const Spacer(),
                          if (playlist.trackCount > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 3, right: 2),
                              child: Text(
                                '${playlist.trackCount}',
                                style: TextStyle(
                                  color: brandPrimary.withValues(alpha: 0.9),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (onToggleFavorite != null)
                            IconButton(
                              tooltip: isFavorite ? 'Убрать из избранного' : 'В избранное',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                              onPressed: onToggleFavorite,
                              icon: Icon(
                                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                                size: 18,
                                color: isFavorite ? const Color(0xFFFFB800) : t.textSecondary,
                              ),
                            ),
                          if (onPreviewTracks != null)
                            IconButton(
                              tooltip: 'Треки',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 24, minHeight: 26),
                              onPressed: onPreviewTracks,
                              icon: Icon(
                                Icons.queue_music_rounded,
                                size: 17,
                                color: t.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        playlist.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.18,
                        ),
                      ),
                      if (playlist.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          playlist.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textSecondary, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoverThumb extends StatelessWidget {
  const _CoverThumb({
    required this.url,
    required this.icon,
    required this.c1,
    required this.c2,
    required this.circular,
  });

  final String? url;
  final IconData icon;
  final Color c1;
  final Color c2;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(circular ? 21 : 11);
    final fallback = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c1, c2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: radius,
      ),
      child: Icon(icon, color: Colors.white, size: 21),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        url!,
        width: 42,
        height: 42,
        cacheWidth: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
