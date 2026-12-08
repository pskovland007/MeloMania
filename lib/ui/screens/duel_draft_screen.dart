import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/duel_state.dart';
import '../../data/models/playlist_model.dart';
import '../../data/providers/provider_registry.dart';
import '../../data/providers/theme_generator.dart';
import '../widgets/themed_background.dart';
import 'duel_screen.dart';
import 'wifi_buzzers_lobby_screen.dart';

class DuelDraftScreen extends StatefulWidget {
  const DuelDraftScreen({
    super.key,
    required this.config,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<DuelDraftScreen> createState() => _DuelDraftScreenState();
}

class _DuelDraftScreenState extends State<DuelDraftScreen> {
  final List<PlaylistModel> _candidates = [];
  final Set<String> _bannedKeys = {};
  bool _loading = true;
  DuelPlayerId _currentBanner = DuelPlayerId.p1;

  @override
  void initState() {
    super.initState();
    _loadFiveThemes();
  }

  Future<void> _loadFiveThemes() async {
    setState(() {
      _loading = true;
      _candidates.clear();
      _bannedKeys.clear();
      _currentBanner = DuelPlayerId.p1;
    });

    final seeds = ThemeGenerator.pickRandomDistinct(8);
    final seen = <String>{};
    for (final seed in seeds) {
      if (_candidates.length >= 5) break;
      final found = await widget.registry.searchPlaylists(seed.query);
      for (final pl in found) {
        if (seen.add(pl.uniqueKey)) {
          _candidates.add(pl);
          break;
        }
      }
    }

    if (_candidates.length < 5) {
      final fallback = await widget.registry.loadCategories();
      for (final pl in fallback) {
        if (_candidates.length >= 5) break;
        if (seen.add(pl.uniqueKey)) _candidates.add(pl);
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _banPlaylist(PlaylistModel pl) {
    if (_bannedKeys.contains(pl.uniqueKey)) return;
    setState(() {
      _bannedKeys.add(pl.uniqueKey);
      _currentBanner =
          _currentBanner == DuelPlayerId.p1 ? DuelPlayerId.p2 : DuelPlayerId.p1;
    });

    final remaining = _candidates.where((c) => !_bannedKeys.contains(c.uniqueKey)).toList();
    if (remaining.length == 1) {
      final winner = remaining.first;
      final nextConfig = widget.config.copyWith(
        playlist: winner,
        themeSource: DuelThemeSource.selected,
      );
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => nextConfig.isWifiMode
              ? WifiBuzzersLobbyScreen(
                  config: nextConfig,
                  settings: widget.settings,
                  registry: widget.registry,
                )
              : DuelScreen(
                  config: nextConfig,
                  settings: widget.settings,
                  registry: widget.registry,
                ),
        ));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final remainingCount = _candidates.length - _bannedKeys.length;
    final turnColor = _currentBanner == DuelPlayerId.p1
        ? const Color(0xFFFF5E73)
        : const Color(0xFF38BDF8);
    final turnName = _currentBanner == DuelPlayerId.p1
        ? widget.config.player1Name
        : widget.config.player2Name;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Отсев тем 5 → 1'),
        actions: [
          IconButton(
            tooltip: 'Другие 5 тем',
            onPressed: _loading ? null : _loadFiveThemes,
            icon: const Icon(Icons.casino_rounded),
          ),
        ],
      ),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ThemedCard(
                            highlightBorder: true,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.gavel_rounded, color: turnColor),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    remainingCount <= 1
                                        ? 'Тема выбрана! Переходим к матчу...'
                                        : '$turnName — вычеркни 1 нелюбимую тему',
                                    style: TextStyle(
                                      color: t.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Expanded(
                            child: ListView.separated(
                              itemCount: _candidates.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, idx) {
                                final pl = _candidates[idx];
                                final banned = _bannedKeys.contains(pl.uniqueKey);
                                final isWinner = !banned && remainingCount == 1;
                                return InkWell(
                                  onTap: (banned || remainingCount <= 1)
                                      ? null
                                      : () => _banPlaylist(pl),
                                  borderRadius: BorderRadius.circular(t.cardRadius),
                                  child: Opacity(
                                    opacity: banned ? 0.38 : 1.0,
                                    child: ThemedCard(
                                      highlightBorder: isWinner,
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isWinner
                                                ? Icons.check_circle_rounded
                                                : (banned
                                                    ? Icons.cancel_rounded
                                                    : Icons.music_note_rounded),
                                            color: isWinner
                                                ? t.success
                                                : (banned ? t.danger : t.accentPrimary),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  pl.title,
                                                  style: TextStyle(
                                                    color: t.textPrimary,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    decoration: banned
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                  ),
                                                ),
                                                if (pl.trackCount > 0)
                                                  Text(
                                                    '${pl.trackCount} треков',
                                                    style: TextStyle(
                                                      color: t.textSecondary,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (!banned && remainingCount > 1)
                                            Text(
                                              'Убрать',
                                              style: TextStyle(
                                                color: t.danger,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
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
