import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/theme_manager.dart';
import '../../data/models/match_config.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../widgets/home_categories_grid.dart';
import '../widgets/home_controls_bar.dart';
import '../widgets/home_launch_bar.dart';
import '../widgets/home_quick_strip.dart';
import '../widgets/mode_selector.dart';
import '../widgets/playlist_tracks_sheet.dart';
import '../widgets/themed_background.dart';
import 'duel_lobby_screen.dart';
import 'match_lobby_screen.dart';
import 'quiz_screen.dart';
import 'settings/settings_screen.dart';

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
  bool _loading = false;
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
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
    });
    final items = await widget.registry.searchPlaylists(trimmed);
    if (!mounted) return;
    setState(() {
      _categories = items;
      _selectedPlaylist = items.isNotEmpty ? items.first : null;
      _loading = false;
    });
  }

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

  void _openDuelLobby() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DuelLobbyScreen(
        initialPlaylist: _selectedPlaylist,
        initialMode: _selectedMode,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final columns = w >= 920 ? 4 : (w >= 600 ? 3 : 2);
    final hasSources = widget.registry.hasAnyConfiguredActiveProvider;

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeControlsBar(
                      searchController: _searchCtrl,
                      isSearchActive: _isSearchActive,
                      loading: _loading,
                      onSearchSubmitted: _runSearch,
                      onSearchCleared: () {
                        _searchCtrl.clear();
                        _loadCategories(freshBatch: false);
                      },
                      onRefreshBatch: () {
                        _searchCtrl.clear();
                        _loadCategories(freshBatch: true);
                      },
                      onOpenSettings: _openSettings,
                    ),
                    if (hasSources) ...[
                      const SizedBox(height: 10),
                      HomeQuickStrip(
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
                          playlist: _selectedPlaylist,
                          format: GameFormat.blitz,
                          clipMode: _selectedMode,
                          endCondition: MatchEndCondition.byTime,
                          trackLimit: 0,
                          timeLimitSeconds: 180,
                          answerStyle: AnswerStyle.fourOptions,
                          isRandomTheme: _selectedPlaylist == null,
                        )),
                        onQuickSurvival: () => _launchSolo(MatchConfig(
                          playlist: _selectedPlaylist,
                          format: GameFormat.survival,
                          clipMode: QuizMode.intro5s,
                          endCondition: MatchEndCondition.byTracks,
                          trackLimit: 0,
                          timeLimitSeconds: 180,
                          answerStyle: AnswerStyle.fourOptions,
                          isRandomTheme: _selectedPlaylist == null,
                        )),
                        onQuickRoulette: () => _launchSolo(MatchConfig(
                          format: GameFormat.roulette,
                          clipMode: _selectedMode,
                          endCondition: MatchEndCondition.byTracks,
                          trackLimit: widget.settings.tracksPerRound,
                          timeLimitSeconds: 180,
                          answerStyle: AnswerStyle.fourOptions,
                        )),
                      ),
                      const SizedBox(height: 8),
                      ModeSelector(
                        selected: _selectedMode,
                        onChanged: (m) => setState(() => _selectedMode = m),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Expanded(
                      child: HomeCategoriesGrid(
                        hasSources: hasSources,
                        loading: _loading,
                        isSearchActive: _isSearchActive,
                        categories: _categories,
                        selectedPlaylist: _selectedPlaylist,
                        columns: columns,
                        onOpenSources: () => _openSettings(initialTab: 0),
                        onSelectPlaylist: (p) => setState(() => _selectedPlaylist = p),
                        onPreviewTracks: (p) => PlaylistTracksSheet.show(
                          context,
                          playlist: p,
                          registry: widget.registry,
                        ),
                      ),
                    ),
                    if (hasSources && _categories.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      HomeLaunchBar(
                        selectedPlaylist: _selectedPlaylist,
                        mode: _selectedMode,
                        onStartSolo: () {
                          if (_selectedPlaylist == null) return;
                          _launchSolo(MatchConfig(
                            playlist: _selectedPlaylist,
                            format: GameFormat.classic,
                            clipMode: _selectedMode,
                            endCondition: MatchEndCondition.byTracks,
                            trackLimit: widget.settings.tracksPerRound,
                            timeLimitSeconds: 180,
                            answerStyle: AnswerStyle.fourOptions,
                          ));
                        },
                        onOpenDuel: _openDuelLobby,
                        onOpenLobby: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => MatchLobbyScreen(
                            initialPlaylist: _selectedPlaylist,
                            initialMode: _selectedMode,
                            settings: widget.settings,
                            registry: widget.registry,
                          ),
                        )),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
