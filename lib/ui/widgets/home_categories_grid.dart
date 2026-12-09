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
    required this.columns,
    required this.onOpenSources,
    required this.onSelectPlaylist,
    required this.onPreviewTracks,
    this.selectedPlaylist,
    this.onTurboStart,
    this.isFavorite,
    this.onToggleFavorite,
    this.emptyMessage,
  });

  final bool hasSources;
  final bool loading;
  final bool isSearchActive;
  final List<PlaylistModel> categories;
  final PlaylistModel? selectedPlaylist;
  final int columns;
  final VoidCallback onOpenSources;
  final ValueChanged<PlaylistModel> onSelectPlaylist;
  final ValueChanged<PlaylistModel>? onTurboStart;
  final ValueChanged<PlaylistModel> onPreviewTracks;
  final bool Function(PlaylistModel)? isFavorite;
  final ValueChanged<PlaylistModel>? onToggleFavorite;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final ratio = columns >= 3 ? 1.04 : 1.06;
    final gap = columns >= 3 ? 12.0 : 10.0;

    if (!hasSources) {
      return HomeEmptyState(onOpenSources: onOpenSources);
    }
    if (loading) {
      return PlaylistSkeletonGrid(columns: columns, aspectRatio: ratio);
    }
    if (categories.isEmpty) {
      return Center(
        child: Text(
          emptyMessage ??
              (isSearchActive
                  ? 'Плейлисты и артисты не найдены.'
                  : 'Список категорий пуст. Нажмите «Обновить» или проверьте источники в настройках.'),
          style: TextStyle(color: t.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: gap,
        mainAxisSpacing: gap,
        childAspectRatio: ratio,
      ),
      itemCount: categories.length,
      itemBuilder: (_, idx) {
        final item = categories[idx];
        return CategoryCard(
          playlist: item,
          selected: selectedPlaylist?.uniqueKey == item.uniqueKey,
          isFavorite: isFavorite?.call(item) ?? false,
          onToggleFavorite: onToggleFavorite == null ? null : () => onToggleFavorite!(item),
          onTap: () => onSelectPlaylist(item),
          onDoubleTap: onTurboStart == null ? null : () => onTurboStart!(item),
          onLongPress: onTurboStart == null ? null : () => onTurboStart!(item),
          onPreviewTracks: () => onPreviewTracks(item),
        );
      },
    );
  }
}
