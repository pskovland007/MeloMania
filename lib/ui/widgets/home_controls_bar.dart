import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/quiz_mode.dart';
import 'mode_selector.dart';

class HomeControlsBar extends StatelessWidget {
  const HomeControlsBar({
    super.key,
    required this.searchController,
    required this.isSearchActive,
    required this.loading,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onRefreshBatch,
    required this.onOpenStats,
    required this.onOpenSettings,
    this.showInlineMode = false,
    this.selectedMode,
    this.onModeChanged,
  });

  final TextEditingController searchController;
  final bool isSearchActive;
  final bool loading;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final VoidCallback onRefreshBatch;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenSettings;
  final bool showInlineMode;
  final QuizMode? selectedMode;
  final ValueChanged<QuizMode>? onModeChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final fill = Color.alphaBlend(t.surface, t.bgSecondary);

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 40,
            child: TextField(
              controller: searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: onSearchSubmitted,
              style: TextStyle(color: t.textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: fill,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                hintText: 'Поиск плейлистов и артистов...',
                hintStyle: TextStyle(color: t.textSecondary, fontSize: 13),
                prefixIcon: Icon(Icons.search_rounded, size: 19, color: t.textSecondary),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(color: t.cardBorder, width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(color: t.accentPrimary, width: 1.2),
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSearchActive)
                      IconButton(
                        tooltip: 'Сбросить поиск',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: onSearchCleared,
                      ),
                    IconButton(
                      tooltip: 'Новая партия подборок',
                      visualDensity: VisualDensity.compact,
                      onPressed: loading ? null : onRefreshBatch,
                      icon: loading
                          ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: t.accentPrimary,
                              ),
                            )
                          : Icon(Icons.refresh_rounded, size: 19, color: t.accentPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showInlineMode && selectedMode != null && onModeChanged != null) ...[
          const SizedBox(width: 10),
          ModeSelector(
            selected: selectedMode!,
            onChanged: onModeChanged!,
            compact: true,
          ),
        ],
        const SizedBox(width: 8),
        _SquareIconBtn(
          tooltip: 'Рекорды и достижения',
          icon: Icons.emoji_events_outlined,
          iconColor: t.warning,
          fill: fill,
          borderColor: t.cardBorder,
          onTap: onOpenStats,
        ),
        const SizedBox(width: 7),
        _SquareIconBtn(
          tooltip: 'Настройки',
          icon: Icons.settings_rounded,
          iconColor: t.textSecondary,
          fill: fill,
          borderColor: t.cardBorder,
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

class _SquareIconBtn extends StatefulWidget {
  const _SquareIconBtn({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.fill,
    required this.borderColor,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Color fill;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  State<_SquareIconBtn> createState() => _SquareIconBtnState();
}

class _SquareIconBtnState extends State<_SquareIconBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: _hovered
              ? Color.alphaBlend(Colors.white.withValues(alpha: 0.06), widget.fill)
              : widget.fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(
              color: _hovered
                  ? Colors.white.withValues(alpha: 0.28)
                  : widget.borderColor,
              width: 1.0,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(widget.icon, size: 19, color: widget.iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
