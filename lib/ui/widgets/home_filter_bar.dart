import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

enum HomeCatalogFilter {
  all,
  favorites,
  artists,
  userPlaylists;

  String get title => switch (this) {
        HomeCatalogFilter.all => 'Все',
        HomeCatalogFilter.favorites => '★ Избранное',
        HomeCatalogFilter.artists => 'Артисты',
        HomeCatalogFilter.userPlaylists => 'Мои',
      };
}

class HomeFilterBar extends StatelessWidget {
  const HomeFilterBar({
    super.key,
    required this.selected,
    required this.favoritesCount,
    required this.hasArtists,
    required this.onChanged,
  });

  final HomeCatalogFilter selected;
  final int favoritesCount;
  final bool hasArtists;
  final ValueChanged<HomeCatalogFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final filter in HomeCatalogFilter.values)
            if (filter != HomeCatalogFilter.artists || hasArtists) ...[
              _FilterChipItem(
                label: filter == HomeCatalogFilter.favorites && favoritesCount > 0
                    ? '★ Избранное ($favoritesCount)'
                    : filter.title,
                selected: selected == filter,
                tokens: t,
                onTap: () => onChanged(filter),
              ),
              const SizedBox(width: 6),
            ],
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatefulWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_FilterChipItem> createState() => _FilterChipItemState();
}

class _FilterChipItemState extends State<_FilterChipItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final darkFill = Color.alphaBlend(t.surface, t.bgSecondary);
    final activeFill = Color.alphaBlend(
      t.accentPrimary.withValues(alpha: 0.20),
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
            color: widget.selected
                ? activeFill
                : (_hovered
                    ? Color.alphaBlend(Colors.white.withValues(alpha: 0.06), darkFill)
                    : darkFill),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.selected
                  ? t.accentPrimary.withValues(alpha: 0.85)
                  : (_hovered ? Colors.white.withValues(alpha: 0.26) : t.cardBorder),
              width: 1.0,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.selected ? t.accentPrimary : t.textPrimary.withValues(alpha: 0.84),
              fontSize: 12,
              fontWeight: widget.selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
