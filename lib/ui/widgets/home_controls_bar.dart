import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';

class HomeControlsBar extends StatelessWidget {
  const HomeControlsBar({
    super.key,
    required this.sourceMode,
    required this.searchController,
    required this.isSearchActive,
    required this.loading,
    required this.onSourceChanged,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onRefresh,
  });

  final MusicSourceMode sourceMode;
  final TextEditingController searchController;
  final bool isSearchActive;
  final bool loading;
  final ValueChanged<MusicSourceMode> onSourceChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<MusicSourceMode>(
          segments: const [
            ButtonSegment(value: MusicSourceMode.yandex, label: Text('Яндекс')),
            ButtonSegment(value: MusicSourceMode.qobuz, label: Text('Qobuz')),
            ButtonSegment(value: MusicSourceMode.both, label: Text('Оба')),
          ],
          selected: {sourceMode},
          onSelectionChanged: (sel) => onSourceChanged(sel.first),
        ),
        SizedBox(
          width: 280,
          child: TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: onSearchSubmitted,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Поиск плейлистов...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: isSearchActive
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onSearchCleared,
                    )
                  : null,
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: 'Обновить список',
          onPressed: loading ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
