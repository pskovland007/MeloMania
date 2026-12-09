import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import 'preset_cover_backdrop.dart';
import 'themed_background.dart';

class HomeLaunchBar extends StatelessWidget {
  const HomeLaunchBar({
    super.key,
    required this.selectedPlaylist,
    required this.mode,
    required this.onStartSolo,
    required this.onOpenDuel,
    required this.onOpenLobby,
  });

  final PlaylistModel? selectedPlaylist;
  final QuizMode mode;
  final VoidCallback onStartSolo;
  final VoidCallback onOpenDuel;
  final VoidCallback onOpenLobby;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 720;
    final playlist = selectedPlaylist;
    final canStart = playlist != null;

    if (isDesktop) {
      return SizedBox(
        width: double.infinity,
        child: ThemedCard(
          highlightBorder: canStart,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              _MiniArtwork(playlist: playlist, tokens: t),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      playlist?.title ?? 'Выберите подборку выше',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      canStart
                          ? '${mode.title}${playlist.trackCount > 0 ? ' • ${playlist.trackCount} треков' : ''}'
                          : 'Нажмите на карточку плейлиста или артиста',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: canStart ? onOpenLobby : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  side: BorderSide(color: t.cardBorder, width: 1.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: const Text('Режимы', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: onOpenDuel,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                icon: const Icon(Icons.people_alt_rounded, size: 18),
                label: const Text('Дуэль / Wi-Fi', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: canStart ? onStartSolo : null,
                style: FilledButton.styleFrom(
                  backgroundColor: t.accentPrimary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('Играть Соло', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ThemedCard(
        highlightBorder: canStart,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _MiniArtwork(playlist: playlist, tokens: t, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    playlist?.title ?? 'Выберите категорию выше',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (canStart) ...[
                  const SizedBox(width: 8),
                  Text(
                    mode.title,
                    style: TextStyle(
                      color: t.accentPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: canStart ? onStartSolo : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: t.accentPrimary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Соло', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: FilledButton.tonalIcon(
                    onPressed: onOpenDuel,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    icon: const Icon(Icons.people_alt_rounded, size: 18),
                    label: const Text('Дуэль', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 42,
                  child: OutlinedButton(
                    onPressed: canStart ? onOpenLobby : null,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: t.cardBorder, width: 1.0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    child: const Icon(Icons.tune_rounded, size: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniArtwork extends StatelessWidget {
  const _MiniArtwork({
    required this.playlist,
    required this.tokens,
    this.size = 44,
  });

  final PlaylistModel? playlist;
  final AppThemeTokens tokens;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    if (playlist == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: radius,
          border: Border.all(color: tokens.cardBorder),
        ),
        child: Icon(Icons.music_note_rounded, color: tokens.textSecondary, size: size * 0.45),
      );
    }

    final url = playlist!.coverUrl;
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: (url != null && url.isNotEmpty)
            ? Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: 140,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) =>
                    PresetCoverBackdrop(playlist: playlist!, compact: true),
              )
            : PresetCoverBackdrop(playlist: playlist!, compact: true),
      ),
    );
  }
}
