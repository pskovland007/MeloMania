import 'package:flutter/material.dart';
import '../../core/storage/favorites_store.dart';
import '../../core/storage/mistakes_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/stats_store.dart';
import '../../core/theme/theme_manager.dart';
import '../../data/models/match_config.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../widgets/home_categories_grid.dart';
import '../widgets/home_controls_bar.dart';
import '../widgets/home_filter_bar.dart';
import '../widgets/home_launch_bar.dart';
import '../widgets/home_quick_strip.dart';
import '../widgets/mode_selector.dart';
import '../widgets/playlist_tracks_sheet.dart';
import '../widgets/themed_background.dart';
import 'duel_lobby_screen.dart';
import 'match_lobby_screen.dart';
import 'quiz_screen.dart';
import 'settings/settings_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.themeManager,
    required this.registry,
  });

  final SettingsStore settings;
  final ThemeManager themeManager;
  final ProviderRegistry registry;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  List<PlaylistModel> _categories = const [];
  PlaylistModel? _selectedPlaylist;
  QuizMode _selectedMode = QuizMode.intro3s;
  HomeCatalogFilter _filter = HomeCatalogFilter.all;
  bool _loading = false;
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
    FavoritesStore.instance.init();
    MistakesStore.instance.init();
    StatsStore.instance.init();
    _loadCategories(freshBatch: false);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories({required bool freshBatch}) async {
    if (!widget.registry.hasAnyConfiguredActiveProvider) {
      setState(() {
        _categories = const [];
        _selectedPlaylist = null;
        _isSearchActive = false;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _isSearchActive = false;
      if (_filter == HomeCatalogFilter.artists) _filter = HomeCatalogFilter.all;
    });
    final items = freshBatch
        ? await widget.registry.loadFreshCategories()
        : await widget.registry.loadCategories();
    if (!mounted) return;
    setState(() {
      _categories = items;
      _selectedPlaylist = items.isNotEmpty ? items.first : null;
      _loading = false;
    });
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return _loadCategories(freshBatch: false);
    setState(() {
      _loading = true;
      _isSearchActive = true;
      _filter = HomeCatalogFilter.all;
    });
    final items = await widget.registry.searchCatalogAndArtists(trimmed);
    if (!mounted) return;
    setState(() {
      _categories = items;
      _selectedPlaylist = items.isNotEmpty ? items.first : null;
      _loading = false;
    });
  }

  List<PlaylistModel> _visibleCategories() {
    final favs = FavoritesStore.instance.items;
    switch (_filter) {
      case HomeCatalogFilter.favorites:
        return favs;
      case HomeCatalogFilter.artists:
        return _categories.where((p) => p.isArtist).toList();
      case HomeCatalogFilter.userPlaylists:
        return _categories
            .where((p) => p.kind == PlaylistKind.user || p.kind == PlaylistKind.wave)
            .toList();
      case HomeCatalogFilter.all:
        if (_isSearchActive || favs.isEmpty) return _categories;
        final seen = <String>{};
        final combined = <PlaylistModel>[];
        for (final p in favs) {
          if (seen.add(p.uniqueKey)) combined.add(p);
        }
        for (final p in _categories) {
          if (seen.add(p.uniqueKey)) combined.add(p);
        }
        return combined;
    }
  }

  String? _emptyHint() => switch (_filter) {
        HomeCatalogFilter.favorites =>
          'Нажми на звёздочку ★ на любой карточке, чтобы закрепить её здесь.',
        HomeCatalogFilter.userPlaylists => 'Личных плейлистов в этом списке пока нет.',
        HomeCatalogFilter.artists => 'Введите имя исполнителя в строке поиска.',
        HomeCatalogFilter.all => null,
      };

  Future<void> _openSettings({int initialTab = 0}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(
        settings: widget.settings,
        themeManager: widget.themeManager,
        registry: widget.registry,
        initialTab: initialTab,
      ),
    ));
    if (mounted) _loadCategories(freshBatch: false);
  }

  void _launchSolo(MatchConfig config) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QuizScreen(
        config: config,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  void _launchMistakes() {
    _launchSolo(MatchConfig(
      format: GameFormat.classic,
      clipMode: _selectedMode,
      endCondition: MatchEndCondition.byTracks,
      trackLimit: 0,
      timeLimitSeconds: 180,
      answerStyle: AnswerStyle.fourOptions,
      isMistakesMode: true,
    ));
  }

  void _openStats() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StatsScreen(onStartMistakes: _launchMistakes),
    ));
  }

  void _openDuelLobby(PlaylistModel? active) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DuelLobbyScreen(
        initialPlaylist: active,
        initialMode: _selectedMode,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  Widget _buildQuickStrip(PlaylistModel? activeSelected) => HomeQuickStrip(
        mistakesCount: MistakesStore.instance.count,
        onQuickMistakes: _launchMistakes,
        onQuickRandom: () => _launchSolo(MatchConfig(
          format: GameFormat.classic,
          clipMode: _selectedMode,
          endCondition: MatchEndCondition.byTracks,
          trackLimit: widget.settings.tracksPerRound,
          timeLimitSeconds: 180,
          answerStyle: AnswerStyle.fourOptions,
          isRandomTheme: true,
        )),
        onQuickBlitz: () => _launchSolo(MatchConfig(
          playlist: activeSelected,
          format: GameFormat.blitz,
          clipMode: _selectedMode,
          endCondition: MatchEndCondition.byTime,
          trackLimit: 0,
          timeLimitSeconds: 180,
          answerStyle: AnswerStyle.fourOptions,
          isRandomTheme: activeSelected == null,
        )),
        onQuickGuessYear: () => _launchSolo(MatchConfig(
          playlist: activeSelected,
          format: GameFormat.guessYear,
          clipMode: QuizMode.intro5s,
          endCondition: MatchEndCondition.byTracks,
          trackLimit: widget.settings.tracksPerRound,
          timeLimitSeconds: 180,
          answerStyle: AnswerStyle.fourOptions,
          isRandomTheme: activeSelected == null,
        )),
        onQuickSurvival: () => _launchSolo(MatchConfig(
          playlist: activeSelected,
          format: GameFormat.survival,
          clipMode: QuizMode.intro5s,
          endCondition: MatchEndCondition.byTracks,
          trackLimit: 0,
          timeLimitSeconds: 180,
          answerStyle: AnswerStyle.fourOptions,
          isRandomTheme: activeSelected == null,
        )),
        onQuickRoulette: () => _launchSolo(MatchConfig(
          format: GameFormat.roulette,
          clipMode: _selectedMode,
          endCondition: MatchEndCondition.byTracks,
          trackLimit: widget.settings.tracksPerRound,
          timeLimitSeconds: 180,
          answerStyle: AnswerStyle.fourOptions,
        )),
      );

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final isWideDesktop = w >= 860;
    final columns = w >= 1140 ? 5 : (w >= 860 ? 4 : (w >= 580 ? 3 : 2));
    final hasSources = widget.registry.hasAnyConfiguredActiveProvider;

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isWideDesktop ? 20 : 14,
                  12,
                  isWideDesktop ? 20 : 14,
                  12,
                ),
                child: ListenableBuilder(
                  listenable: Listenable.merge([
                    FavoritesStore.instance,
                    MistakesStore.instance,
                  ]),
                  builder: (context, _) {
                    final visible = _visibleCategories();
                    final activeSelected = visible.any(
                      (p) => p.uniqueKey == _selectedPlaylist?.uniqueKey,
                    )
                        ? _selectedPlaylist
                        : (visible.isNotEmpty ? visible.first : _selectedPlaylist);

                    final filterBar = HomeFilterBar(
                      selected: _filter,
                      favoritesCount: FavoritesStore.instance.count,
                      hasArtists: _categories.any((p) => p.isArtist),
                      onChanged: (f) => setState(() => _filter = f),
                    );
                    final quickStrip = _buildQuickStrip(activeSelected);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HomeControlsBar(
                          searchController: _searchCtrl,
                          isSearchActive: _isSearchActive,
                          loading: _loading,
                          showInlineMode: isWideDesktop && hasSources,
                          selectedMode: _selectedMode,
                          onModeChanged: (m) => setState(() => _selectedMode = m),
                          onSearchSubmitted: _runSearch,
                          onSearchCleared: () {
                            _searchCtrl.clear();
                            _loadCategories(freshBatch: false);
                          },
                          onRefreshBatch: () {
                            _searchCtrl.clear();
                            _loadCategories(freshBatch: true);
                          },
                          onOpenStats: _openStats,
                          onOpenSettings: _openSettings,
                        ),
                        if (hasSources) ...[
                          const SizedBox(height: 10),
                          if (isWideDesktop)
                            Row(
                              children: [
                                filterBar,
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: quickStrip,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            quickStrip,
                            const SizedBox(height: 8),
                            ModeSelector(
                              selected: _selectedMode,
                              onChanged: (m) => setState(() => _selectedMode = m),
                            ),
                            const SizedBox(height: 8),
                            filterBar,
                          ],
                        ],
                        const SizedBox(height: 10),
                        Expanded(
                          child: HomeCategoriesGrid(
                            hasSources: hasSources,
                            loading: _loading,
                            isSearchActive: _isSearchActive,
                            categories: visible,
                            selectedPlaylist: activeSelected,
                            columns: columns,
                            emptyMessage: _emptyHint(),
                            isFavorite: FavoritesStore.instance.isFavorite,
                            onToggleFavorite: (p) => FavoritesStore.instance.toggle(p),
                            onOpenSources: () => _openSettings(initialTab: 0),
                            onSelectPlaylist: (p) => setState(() => _selectedPlaylist = p),
                            onPreviewTracks: (p) => PlaylistTracksSheet.show(
                              context,
                              playlist: p,
                              registry: widget.registry,
                            ),
                          ),
                        ),
                        if (hasSources && (visible.isNotEmpty || activeSelected != null)) ...[
                          const SizedBox(height: 10),
                          HomeLaunchBar(
                            selectedPlaylist: activeSelected,
                            mode: _selectedMode,
                            onStartSolo: () {
                              if (activeSelected == null) return;
                              _launchSolo(MatchConfig(
                                playlist: activeSelected,
                                format: GameFormat.classic,
                                clipMode: _selectedMode,
                                endCondition: MatchEndCondition.byTracks,
                                trackLimit: widget.settings.tracksPerRound,
                                timeLimitSeconds: 180,
                                answerStyle: AnswerStyle.fourOptions,
                              ));
                            },
                            onOpenDuel: () => _openDuelLobby(activeSelected),
                            onOpenLobby: () => Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => MatchLobbyScreen(
                                initialPlaylist: activeSelected,
                                initialMode: _selectedMode,
                                settings: widget.settings,
                                registry: widget.registry,
                              ),
                            )),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
