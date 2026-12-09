import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';
import 'preset_cover_backdrop.dart';

class CategoryCard extends StatefulWidget {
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

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final playlist = widget.playlist;
    final isYandex = playlist.source == MusicSource.yandex;
    final brandPrimary = isYandex ? const Color(0xFFFFB800) : const Color(0xFF38BDF8);
    final brandSecondary = isYandex ? const Color(0xFFFF6B35) : const Color(0xFF2563EB);
    final radius = BorderRadius.circular(t.cardRadius);
    final hasCover = playlist.coverUrl != null && playlist.coverUrl!.isNotEmpty;

    final borderColor = widget.selected
        ? brandPrimary
        : (_hovered
            ? Colors.white.withValues(alpha: 0.34)
            : Colors.white.withValues(alpha: 0.13));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: borderColor,
            width: widget.selected ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.38 : 0.24),
              blurRadius: _hovered ? 18 : 10,
              offset: Offset(0, _hovered ? 6 : 3),
            ),
            if (widget.selected)
              BoxShadow(
                color: brandPrimary.withValues(alpha: 0.24),
                blurRadius: 16,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(t.cardRadius - 1),
          child: Material(
            color: t.bgSecondary,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: brandPrimary.withValues(alpha: 0.18),
              highlightColor: Colors.transparent,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Полноразмерный фон-обложка с плавным зумом при наведении
                  AnimatedScale(
                    scale: _hovered ? 1.05 : 1.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: hasCover
                        ? Image.network(
                            playlist.coverUrl!,
                            fit: BoxFit.cover,
                            cacheWidth: 520,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, __, ___) =>
                                PresetCoverBackdrop(playlist: playlist),
                          )
                        : PresetCoverBackdrop(playlist: playlist),
                  ),

                  // Верхний и нижний градиенты для идеальной читаемости текста и кнопок
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.32, 0.62, 1.0],
                          colors: [
                            Color(0x66000000),
                            Color(0x14000000),
                            Color(0x8A080C14),
                            Color(0xE8080C14),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Тонкий верхний цветовой маркер источника (Яндекс / Qobuz)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: widget.selected ? 3.0 : 2.0,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [brandPrimary, brandSecondary],
                        ),
                      ),
                    ),
                  ),

                  // Контент поверх обложки
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (playlist.trackCount > 0 || playlist.isArtist)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.56),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: brandPrimary.withValues(alpha: 0.45),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (playlist.isArtist) ...[
                                      Icon(
                                        Icons.person_rounded,
                                        size: 12,
                                        color: brandPrimary,
                                      ),
                                      if (playlist.trackCount > 0)
                                        const SizedBox(width: 3),
                                    ],
                                    if (playlist.trackCount > 0)
                                      Text(
                                        '${playlist.trackCount}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            const Spacer(),
                            if (widget.onToggleFavorite != null)
                              _CardGlassAction(
                                tooltip: widget.isFavorite
                                    ? 'Убрать из избранного'
                                    : 'В избранное',
                                icon: widget.isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: widget.isFavorite
                                    ? const Color(0xFFFFB800)
                                    : Colors.white.withValues(alpha: 0.9),
                                onTap: widget.onToggleFavorite!,
                              ),
                            if (widget.onPreviewTracks != null) ...[
                              const SizedBox(width: 5),
                              _CardGlassAction(
                                tooltip: 'Показать треки',
                                icon: Icons.queue_music_rounded,
                                color: Colors.white.withValues(alpha: 0.9),
                                onTap: widget.onPreviewTracks!,
                              ),
                            ],
                          ],
                        ),
                        const Spacer(),
                        Text(
                          playlist.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 1.18,
                            shadows: [
                              Shadow(color: Color(0xB3000000), blurRadius: 6),
                            ],
                          ),
                        ),
                        if (playlist.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            playlist.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.76),
                              fontSize: 11.2,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardGlassAction extends StatelessWidget {
  const _CardGlassAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.54),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16), width: 1.0),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(icon, size: 15.5, color: color),
          ),
        ),
      ),
    );
  }
}
