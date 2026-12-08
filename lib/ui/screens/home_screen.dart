import 'package:flutter/material.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/theme/theme_manager.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../widgets/brand_header.dart';
import '../widgets/category_card.dart';
import '../widgets/home_controls_bar.dart';
import '../widgets/home_empty_state.dart';
import '../widgets/home_launch_bar.dart';
import '../widgets/mode_selector.dart';
import '../widgets/playlist_tracks_sheet.dart';
import '../widgets/themed_background.dart';
import 'logs_screen.dart';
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
    _loadCategories();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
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
    final items = await widget.registry.loadCategories();
    if (!mounted) return;
    setState(() {
      _categories = items;
      _selectedPlaylist = items.isNotEmpty ? items.first : null;
      _loading = false;
    });
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return _loadCategories();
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

  Future<void> _switchSource(MusicSourceMode mode) async {
    await widget.settings.setSourceMode(mode);
    AppLogger.instance.info('HOME', 'Источник переключён: ${mode.name}');
    _searchCtrl.clear();
    await _loadCategories();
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
    if (mounted) _loadCategories();
  }

  void _startSolo() {
    final playlist = _selectedPlaylist;
    if (playlist == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QuizScreen(
        playlist: playlist,
        mode: _selectedMode,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final columns = w >= 920 ? 4 : (w >= 600 ? 3 : 2);
    final showLaunch = widget.registry.hasAnyConfiguredActiveProvider && _categories.isNotEmpty;

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BrandHeader(
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Журнал логов',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const LogsScreen()),
                            ),
                            icon: const Icon(Icons.article_outlined),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Настройки',
                            onPressed: _openSettings,
                            icon: const Icon(Icons.settings_rounded),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    HomeControlsBar(
                      sourceMode: widget.settings.sourceMode,
                      searchController: _searchCtrl,
                      isSearchActive: _isSearchActive,
                      loading: _loading,
                      onSourceChanged: _switchSource,
                      onSearchSubmitted: _runSearch,
                      onSearchCleared: () {
                        _searchCtrl.clear();
                        _loadCategories();
                      },
                      onRefresh: _loadCategories,
                    ),
                    const SizedBox(height: 10),
                    ModeSelector(
                      selected: _selectedMode,
                      onChanged: (m) => setState(() => _selectedMode = m),
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: _buildBody(t, columns)),
                    if (showLaunch) ...[
                      const SizedBox(height: 10),
                      HomeLaunchBar(
                        selectedPlaylist: _selectedPlaylist,
                        mode: _selectedMode,
                        onStartSolo: _startSolo,
                        onStartDuelPlaceholder: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Режим MeloDuel добавится на Этапе 4')),
                        ),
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

  Widget _buildBody(AppThemeTokens t, int columns) {
    if (!widget.registry.hasAnyConfiguredActiveProvider) {
      return HomeEmptyState(onOpenSources: () => _openSettings(initialTab: 0));
    }
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_categories.isEmpty) {
      return Center(
        child: Text(
          _isSearchActive ? 'Плейлисты не найдены.' : 'Список категорий пуст. Проверьте токен или логи.',
          style: TextStyle(color: t.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.32,
      ),
      itemCount: _categories.length,
      itemBuilder: (_, idx) => CategoryCard(
        playlist: _categories[idx],
        selected: _selectedPlaylist?.uniqueKey == _categories[idx].uniqueKey,
        onTap: () => setState(() => _selectedPlaylist = _categories[idx]),
        onPreviewTracks: () => PlaylistTracksSheet.show(
          context,
          playlist: _categories[idx],
          registry: widget.registry,
        ),
      ),
    );
  }
}
