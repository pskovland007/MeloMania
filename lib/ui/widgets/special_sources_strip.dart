import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';

enum SpecialSourceType {
  randomTheme,
  roulette,
  draft5to1,
  mistakes;

  String get title => switch (this) {
        SpecialSourceType.randomTheme => 'Случайная тема',
        SpecialSourceType.roulette => 'Рулетка жанров',
        SpecialSourceType.draft5to1 => 'Отсев тем 5 → 1',
        SpecialSourceType.mistakes => 'Работа над ошибками',
      };

  String get shortLabel => switch (this) {
        SpecialSourceType.randomTheme => 'Случайная',
        SpecialSourceType.roulette => 'Рулетка',
        SpecialSourceType.draft5to1 => 'Отсев 5 → 1',
        SpecialSourceType.mistakes => 'Ошибки',
      };

  String get subtitle => switch (this) {
        SpecialSourceType.randomTheme => 'Подберётся случайно из 36 популярных тем',
        SpecialSourceType.roulette => 'Свежий микс хитов из разных жанров',
        SpecialSourceType.draft5to1 => 'Вычёркивайте 5 случайных тем до последней',
        SpecialSourceType.mistakes => 'Повтори треки, на которых были промахи',
      };

  IconData get icon => switch (this) {
        SpecialSourceType.randomTheme => Icons.casino_rounded,
        SpecialSourceType.roulette => Icons.autorenew_rounded,
        SpecialSourceType.draft5to1 => Icons.gavel_rounded,
        SpecialSourceType.mistakes => Icons.psychology_rounded,
      };
}

class GameTopicSource {
  const GameTopicSource.playlist(this.playlist) : special = null;
  const GameTopicSource.special(this.special) : playlist = null;

  final PlaylistModel? playlist;
  final SpecialSourceType? special;

  bool get isPlaylist => playlist != null;
  bool get isMistakes => special == SpecialSourceType.mistakes;
  bool get isDraft => special == SpecialSourceType.draft5to1;
  bool get isRoulette => special == SpecialSourceType.roulette;
  bool get isRandom => special == SpecialSourceType.randomTheme;

  String get title => playlist?.title ?? special!.title;

  String get subtitle {
    if (playlist != null) {
      if (playlist!.subtitle.isNotEmpty) return playlist!.subtitle;
      if (playlist!.trackCount > 0) return '${playlist!.trackCount} треков';
      return 'Подборка треков';
    }
    return special!.subtitle;
  }

  String? get coverUrl => playlist?.coverUrl;
}

class SpecialSourcesStrip extends StatelessWidget {
  const SpecialSourcesStrip({
    super.key,
    required this.mistakesCount,
    required this.onSelectSpecial,
  });

  final int mistakesCount;
  final ValueChanged<SpecialSourceType> onSelectSpecial;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SpecialSourcePill(
            icon: SpecialSourceType.randomTheme.icon,
            label: SpecialSourceType.randomTheme.shortLabel,
            color: t.accentPrimary,
            tokens: t,
            onTap: () => onSelectSpecial(SpecialSourceType.randomTheme),
          ),
          const SizedBox(width: 7),
          _SpecialSourcePill(
            icon: SpecialSourceType.roulette.icon,
            label: SpecialSourceType.roulette.shortLabel,
            color: t.accentSecondary,
            tokens: t,
            onTap: () => onSelectSpecial(SpecialSourceType.roulette),
          ),
          const SizedBox(width: 7),
          _SpecialSourcePill(
            icon: SpecialSourceType.draft5to1.icon,
            label: SpecialSourceType.draft5to1.shortLabel,
            color: t.warning,
            tokens: t,
            onTap: () => onSelectSpecial(SpecialSourceType.draft5to1),
          ),
          if (mistakesCount > 0) ...[
            const SizedBox(width: 7),
            _SpecialSourcePill(
              icon: SpecialSourceType.mistakes.icon,
              label: '${SpecialSourceType.mistakes.shortLabel} ($mistakesCount)',
              color: const Color(0xFFA855F7),
              tokens: t,
              onTap: () => onSelectSpecial(SpecialSourceType.mistakes),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecialSourcePill extends StatefulWidget {
  const _SpecialSourcePill({
    required this.icon,
    required this.label,
    required this.color,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_SpecialSourcePill> createState() => _SpecialSourcePillState();
}

class _SpecialSourcePillState extends State<_SpecialSourcePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = Color.alphaBlend(
      widget.color.withValues(alpha: _hovered ? 0.22 : 0.12),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.color.withValues(alpha: _hovered ? 0.75 : 0.38),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: widget.color),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
