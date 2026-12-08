import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import 'category_card.dart';
import 'home_empty_state.dart';
import 'playlist_skeleton_grid.dart';

class HomeCategoriesGrid extends StatelessWidget {
  const HomeCategoriesGrid({
    super.key,
    required this.hasSources,
    required this.loading,
    required this.isSearchActive,
    required this.categories,
    required this.selectedPlaylist,
    required this.columns,
    required this.onOpenSources,
    required this.onSelectPlaylist,
    required this.onPreviewTracks,
  });

  final bool hasSources;
  final bool loading;
  final bool isSearchActive;
  final List<PlaylistModel> categories;
  final PlaylistModel? selectedPlaylist;
  final int columns;
  final VoidCallback onOpenSources;
  final ValueChanged<PlaylistModel> onSelectPlaylist;
  final ValueChanged<PlaylistModel> onPreviewTracks;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    if (!hasSources) {
      return HomeEmptyState(onOpenSources: onOpenSources);
    }
    if (loading) return PlaylistSkeletonGrid(columns: columns);
    if (categories.isEmpty) {
      return Center(
        child: Text(
          isSearchActive
              ? 'Популярные плейлисты не найдены.'
              : 'Список категорий пуст. Нажмите «Обновить» или проверьте источники в настройках.',
          style: TextStyle(color: t.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 1.28,
      ),
      itemCount: categories.length,
      itemBuilder: (_, idx) {
        final item = categories[idx];
        return CategoryCard(
          playlist: item,
          selected: selectedPlaylist?.uniqueKey == item.uniqueKey,
          onTap: () => onSelectPlaylist(item),
          onPreviewTracks: () => onPreviewTracks(item),
        );
      },
    );
  }
}
