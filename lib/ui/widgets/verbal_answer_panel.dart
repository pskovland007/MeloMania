import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/track_model.dart';
import 'themed_background.dart';

class VerbalAnswerPanel extends StatelessWidget {
  const VerbalAnswerPanel({
    super.key,
    required this.track,
    required this.answerRevealed,
    required this.onReveal,
    required this.onMarkResult,
  });

  final TrackModel track;
  final bool answerRevealed;
  final VoidCallback onReveal;
  final ValueChanged<bool> onMarkResult;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    if (!answerRevealed) {
      return Center(
        child: SizedBox(
          width: double.infinity,
          height: 68,
          child: FilledButton.icon(
            onPressed: onReveal,
            style: FilledButton.styleFrom(
              backgroundColor: t.accentPrimary,
              foregroundColor: Colors.black,
            ),
            icon: const Icon(Icons.visibility_rounded),
            label: const Text(
              'Назвал вслух — показать ответ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ThemedCard(
          highlightBorder: true,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: track.coverUrl != null
                    ? Image.network(
                        track.coverUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _fallback(t),
                      )
                    : _fallback(t),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => onMarkResult(false),
                style: FilledButton.styleFrom(
                  backgroundColor: t.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Не угадал', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => onMarkResult(true),
                style: FilledButton.styleFrom(
                  backgroundColor: t.success,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Угадал!', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _fallback(AppThemeTokens t) => Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(gradient: t.accentGradient),
        child: const Icon(Icons.album_rounded, color: Colors.white, size: 30),
      );
}
