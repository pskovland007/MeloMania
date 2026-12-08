import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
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
    final playlist = selectedPlaylist;
    final canStart = playlist != null;

    return SizedBox(
      width: double.infinity,
      child: ThemedCard(
        highlightBorder: canStart,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.people_alt_rounded, size: 18),
                    label: const Text('Дуэль', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  height: 44,
                  child: OutlinedButton(
                    onPressed: canStart ? onOpenLobby : null,
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Icon(Icons.tune_rounded, size: 19),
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
