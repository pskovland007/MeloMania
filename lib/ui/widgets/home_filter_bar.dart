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
              const SizedBox(width: 7),
            ],
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? tokens.accentPrimary.withValues(alpha: 0.2)
              : tokens.surface.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? tokens.accentPrimary : tokens.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? tokens.accentPrimary : tokens.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
