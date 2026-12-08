import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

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
  });

  final TextEditingController searchController;
  final bool isSearchActive;
  final bool loading;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final VoidCallback onRefreshBatch;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: onSearchSubmitted,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              hintText: 'Поиск плейлистов и артистов...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSearchActive)
                    IconButton(
                      tooltip: 'Сбросить поиск',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onSearchCleared,
                    ),
                  IconButton(
                    tooltip: 'Новая партия подборок',
                    visualDensity: VisualDensity.compact,
                    onPressed: loading ? null : onRefreshBatch,
                    icon: loading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.accentPrimary,
                            ),
                          )
                        : Icon(Icons.refresh_rounded, size: 20, color: t.accentPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        SizedBox(
          width: 40,
          height: 40,
          child: IconButton(
            tooltip: 'Рекорды и достижения',
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              backgroundColor: t.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.buttonRadius),
                side: BorderSide(color: t.cardBorder),
              ),
            ),
            onPressed: onOpenStats,
            icon: Icon(Icons.emoji_events_outlined, size: 20, color: t.warning),
          ),
        ),
        const SizedBox(width: 7),
        SizedBox(
          width: 40,
          height: 40,
          child: IconButton(
            tooltip: 'Настройки',
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              backgroundColor: t.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.buttonRadius),
                side: BorderSide(color: t.cardBorder),
              ),
            ),
            onPressed: onOpenSettings,
            icon: Icon(Icons.settings_rounded, size: 20, color: t.textSecondary),
          ),
        ),
      ],
    );
  }
}
