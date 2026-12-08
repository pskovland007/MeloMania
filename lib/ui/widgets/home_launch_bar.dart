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
    required this.onStartDuelPlaceholder,
  });

  final PlaylistModel? selectedPlaylist;
  final QuizMode mode;
  final VoidCallback onStartSolo;
  final VoidCallback onStartDuelPlaceholder;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final playlist = selectedPlaylist;
    final canStart = playlist != null;

    return ThemedCard(
      highlightBorder: canStart,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 160, maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  playlist?.title ?? 'Выберите категорию выше',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  canStart
                      ? 'Режим: ${mode.title} (${mode.subtitle})'
                      : 'Нажмите на любую карточку плейлиста',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: canStart ? onStartSolo : null,
                style: FilledButton.styleFrom(
                  backgroundColor: t.accentPrimary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Играть Соло', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: canStart ? onStartDuelPlaceholder : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                icon: const Icon(Icons.people_alt_rounded, size: 18),
                label: const Text('Дуэль'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
