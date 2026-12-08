import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';
import 'themed_background.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.playlist,
    required this.onTap,
    this.selected = false,
    this.onPreviewTracks,
  });

  final PlaylistModel playlist;
  final VoidCallback onTap;
  final bool selected;
  final VoidCallback? onPreviewTracks;

  IconData _fallbackIcon() => switch (playlist.kind) {
        PlaylistKind.chart => Icons.trending_up_rounded,
        PlaylistKind.wave => Icons.waves_rounded,
        PlaylistKind.editorial => Icons.auto_awesome_rounded,
        PlaylistKind.user => Icons.favorite_rounded,
        PlaylistKind.search => Icons.search_rounded,
        PlaylistKind.preset => Icons.music_note_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final badgeColor =
        playlist.source == MusicSource.yandex ? t.accentPrimary : t.accentSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(t.cardRadius),
      child: ThemedCard(
        padding: const EdgeInsets.all(12),
        highlightBorder: selected,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CoverThumb(url: playlist.coverUrl, icon: _fallbackIcon(), tokens: t),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          playlist.source.shortBadge,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (playlist.trackCount > 0) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${playlist.trackCount} треков',
                          style: TextStyle(color: t.textSecondary, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onPreviewTracks != null)
                  IconButton(
                    tooltip: 'Список треков',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: onPreviewTracks,
                    icon: Icon(Icons.queue_music_rounded, size: 18, color: t.textSecondary),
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
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            if (playlist.subtitle.isNotEmpty) ...[
              const SizedBox(height: 3),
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
    );
  }
}

class _CoverThumb extends StatelessWidget {
  const _CoverThumb({required this.url, required this.icon, required this.tokens});

  final String? url;
  final IconData icon;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: tokens.accentGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Colors.white, size: 22),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url!,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
