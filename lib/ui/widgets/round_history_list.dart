import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../game/engine/quiz_stats.dart';
import 'themed_background.dart';

class RoundHistoryList extends StatelessWidget {
  const RoundHistoryList({super.key, required this.records});

  final List<RoundTrackRecord> records;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();
    final t = AppThemeTokens.of(context);

    return ThemedCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          leading: Icon(Icons.queue_music_rounded, color: t.accentPrimary),
          title: Text(
            'Треклист раунда (${records.length})',
            style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          subtitle: Text(
            'Нажми на трек, чтобы скопировать название',
            style: TextStyle(color: t.textSecondary, fontSize: 11.5),
          ),
          children: [
            for (var i = 0; i < records.length; i++) ...[
              _TrackHistoryRow(index: i + 1, record: records[i]),
              if (i != records.length - 1) Divider(height: 8, color: t.cardBorder),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackHistoryRow extends StatelessWidget {
  const _TrackHistoryRow({required this.index, required this.record});

  final int index;
  final RoundTrackRecord record;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final track = record.track;
    final copyText = '${track.artist} — ${track.title}';

    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: copyText));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Скопировано: $copyText'), duration: const Duration(seconds: 2)),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: track.coverUrl != null
                  ? Image.network(
                      track.coverUrl!,
                      width: 40,
                      height: 40,
                      cacheWidth: 84,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallback(t),
                    )
                  : _fallback(t),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$index. ${track.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: t.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (record.isCorrect)
              Text(
                '+${record.pointsEarned}',
                style: TextStyle(color: t.success, fontSize: 12.5, fontWeight: FontWeight.w800),
              )
            else
              Icon(Icons.close_rounded, color: t.danger, size: 18),
            const SizedBox(width: 6),
            Icon(Icons.copy_rounded, size: 15, color: t.textSecondary.withValues(alpha: 0.7)),
          ],
        ),
      ),
    );
  }

  Widget _fallback(AppThemeTokens t) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(gradient: t.accentGradient),
        child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 18),
      );
}
