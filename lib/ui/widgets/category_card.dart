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
  });

  final PlaylistModel playlist;
  final VoidCallback onTap;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _CoverThumb(url: playlist.coverUrl, icon: _fallbackIcon(), tokens: t),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                        const SizedBox(height: 6),
                        Text(
                          '${playlist.trackCount} треков',
                          style: TextStyle(color: t.textSecondary, fontSize: 11),
                        ),
                      ],
                    ],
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
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: tokens.accentGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url!,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
