import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/storage/favorites_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../screens/duel_draft_screen.dart';
import '../screens/duel_screen.dart';
import '../screens/party_lobby_screen.dart';
import '../screens/quiz_screen.dart';
import 'game_setup_rules_section.dart';
import 'playlist_tracks_sheet.dart';
import 'preset_cover_backdrop.dart';
import 'special_sources_strip.dart';

class GameSetupSheet extends StatefulWidget {
  const GameSetupSheet({
    super.key,
    required this.source,
    required this.settings,
    required this.registry,
    required this.isDesktopDialog,
  });

  final GameTopicSource source;
  final SettingsStore settings;
  final ProviderRegistry registry;
  final bool isDesktopDialog;

  static Future<void> show(
    BuildContext context, {
    required GameTopicSource source,
    required SettingsStore settings,
    required ProviderRegistry registry,
  }) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 720;
    if (isDesktop) {
      return showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Настройка игры',
        barrierColor: Colors.black.withValues(alpha: 0.56),
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (ctx, _, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
              child: GameSetupSheet(
                source: source,
                settings: settings,
                registry: registry,
                isDesktopDialog: true,
              ),
            ),
          ),
        ),
        transitionBuilder: (ctx, anim, _, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10 * curved.value, sigmaY: 10 * curved.value),
            child: FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
          ),
          child: GameSetupSheet(
            source: source,
            settings: settings,
            registry: registry,
            isDesktopDialog: false,
          ),
        ),
      ),
    );
  }

  /// Турбо-старт (двойной клик на ПК или долгое нажатие на телефоне)
  static void turboLaunch(
    BuildContext context, {
    required GameTopicSource source,
    required SettingsStore settings,
    required ProviderRegistry registry,
  }) {
    final clipMode = QuizMode.values.firstWhere(
      (e) => e.name == settings.lastClipMode,
      orElse: () => QuizMode.intro3s,
    );
    final soloFormat = GameFormat.values.firstWhere(
      (e) => e.name == settings.lastSoloFormat && e != GameFormat.roulette,
      orElse: () => GameFormat.classic,
    );
    final partyMode = DuelInputMode.values.firstWhere(
      (e) => e.name == settings.lastPartyMode,
      orElse: () => DuelInputMode.singleDevice,
    );
    final endCond = MatchEndCondition.values.firstWhere(
      (e) => e.name == settings.lastEndCondition,
      orElse: () => MatchEndCondition.byTracks,
    );
    final answerStyle = AnswerStyle.values.firstWhere(
      (e) => e.name == settings.lastAnswerStyle,
      orElse: () => AnswerStyle.fourOptions,
    );

    final isParty = source.isDraft ? true : (source.isMistakes ? false : settings.lastIsParty);
    _navigateToMatch(
      Navigator.of(context),
      source: source,
      settings: settings,
      registry: registry,
      isParty: isParty,
      soloFormat: soloFormat,
      partyMode: partyMode,
      partyBlitz: settings.lastPartyBlitz,
      clipMode: clipMode,
      endCondition: endCond,
      trackLimit: settings.tracksPerRound,
      timeLimitSeconds: settings.lastTimeLimitSeconds,
      answerStyle: answerStyle,
      p1Name: settings.lastPlayer1Name,
      p2Name: settings.lastPlayer2Name,
    );
  }

  static void _navigateToMatch(
    NavigatorState navigator, {
    required GameTopicSource source,
    required SettingsStore settings,
    required ProviderRegistry registry,
    required bool isParty,
    required GameFormat soloFormat,
    required DuelInputMode partyMode,
    required bool partyBlitz,
    required QuizMode clipMode,
    required MatchEndCondition endCondition,
    required int trackLimit,
    required int timeLimitSeconds,
    required AnswerStyle answerStyle,
    required String p1Name,
    required String p2Name,
  }) {
    if (!isParty || source.isMistakes) {
      final config = MatchConfig(
        playlist: source.playlist,
        format: source.isMistakes ? GameFormat.classic : soloFormat,
        clipMode: clipMode,
        endCondition: soloFormat == GameFormat.blitz
            ? MatchEndCondition.byTime
            : endCondition,
        trackLimit: source.isMistakes ? 0 : trackLimit,
        timeLimitSeconds: timeLimitSeconds,
        answerStyle: soloFormat == GameFormat.guessYear
            ? AnswerStyle.fourOptions
            : answerStyle,
        isRandomTheme: source.isRandom,
        isMistakesMode: source.isMistakes,
        isRouletteSource: source.isRoulette,
      );
      navigator.push(MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          config: config,
          settings: settings,
          registry: registry,
        ),
      ));
      return;
    }

    final themeSrc = source.isDraft
        ? DuelThemeSource.draft5to1
        : (source.isRoulette
            ? DuelThemeSource.roulette
            : (source.isRandom
                ? DuelThemeSource.randomTheme
                : DuelThemeSource.selected));

    final effectiveStyle =
        partyMode == DuelInputMode.wifiArena && answerStyle == AnswerStyle.verbal
            ? AnswerStyle.fourOptions
            : answerStyle;

    final duelConfig = DuelConfig(
      playlist: source.playlist,
      themeSource: themeSrc,
      isBlitz: partyBlitz,
      clipMode: clipMode,
      endCondition: partyBlitz ? MatchEndCondition.byTime : endCondition,
      trackLimit: trackLimit > 0 ? trackLimit : 10,
      timeLimitSeconds: timeLimitSeconds,
      answerStyle: effectiveStyle,
      inputMode: partyMode,
      player1Name: p1Name.trim().isEmpty ? 'Красная' : p1Name.trim(),
      player2Name: p2Name.trim().isEmpty ? 'Синяя' : p2Name.trim(),
    );

    if (source.isDraft) {
      navigator.push(MaterialPageRoute<void>(
        builder: (_) => DuelDraftScreen(
          config: duelConfig,
          settings: settings,
          registry: registry,
        ),
      ));
      return;
    }

    navigator.push(MaterialPageRoute<void>(
      builder: (_) => duelConfig.isWifiMode
          ? PartyLobbyScreen(
              config: duelConfig,
              settings: settings,
              registry: registry,
            )
          : DuelScreen(
              config: duelConfig,
              settings: settings,
              registry: registry,
            ),
    ));
  }

  @override
  State<GameSetupSheet> createState() => _GameSetupSheetState();
}

class _GameSetupSheetState extends State<GameSetupSheet> {
  late bool _isParty;
  late GameFormat _soloFormat;
  late DuelInputMode _partyMode;
  late bool _partyBlitz;
  late QuizMode _clipMode;
  late MatchEndCondition _endCondition;
  late int _trackLimit;
  late int _timeLimitSeconds;
  late AnswerStyle _answerStyle;
  late final TextEditingController _p1Ctrl;
  late final TextEditingController _p2Ctrl;
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    _isParty = widget.source.isDraft
        ? true
        : (widget.source.isMistakes ? false : s.lastIsParty);
    _soloFormat = GameFormat.values.firstWhere(
      (e) => e.name == s.lastSoloFormat && e != GameFormat.roulette,
      orElse: () => GameFormat.classic,
    );
    _partyMode = DuelInputMode.values.firstWhere(
      (e) => e.name == s.lastPartyMode,
      orElse: () => DuelInputMode.singleDevice,
    );
    _partyBlitz = s.lastPartyBlitz;
    _clipMode = QuizMode.values.firstWhere(
      (e) => e.name == s.lastClipMode,
      orElse: () => QuizMode.intro3s,
    );
    _endCondition = MatchEndCondition.values.firstWhere(
      (e) => e.name == s.lastEndCondition,
      orElse: () => MatchEndCondition.byTracks,
    );
    _trackLimit = s.tracksPerRound;
    _timeLimitSeconds = s.lastTimeLimitSeconds;
    _answerStyle = AnswerStyle.values.firstWhere(
      (e) => e.name == s.lastAnswerStyle,
      orElse: () => AnswerStyle.fourOptions,
    );
    _p1Ctrl = TextEditingController(text: s.lastPlayer1Name);
    _p2Ctrl = TextEditingController(text: s.lastPlayer2Name);
  }

  @override
  void dispose() {
    _p1Ctrl.dispose();
    _p2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _onStartPressed() async {
    await widget.settings.saveLastGameSetup(
      isParty: _isParty,
      soloFormat: _soloFormat.name,
      clipMode: _clipMode.name,
      partyMode: _partyMode.name,
      partyBlitz: _partyBlitz,
      endCondition: _endCondition.name,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle.name,
      player1Name: _p1Ctrl.text,
      player2Name: _p2Ctrl.text,
    );
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    GameSetupSheet._navigateToMatch(
      navigator,
      source: widget.source,
      settings: widget.settings,
      registry: widget.registry,
      isParty: _isParty,
      soloFormat: _soloFormat,
      partyMode: _partyMode,
      partyBlitz: _partyBlitz,
      clipMode: _clipMode,
      endCondition: _endCondition,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle,
      p1Name: _p1Ctrl.text,
      p2Name: _p2Ctrl.text,
    );
  }

  String _ctaLabel() {
    if (widget.source.isMistakes) return 'ПОВТОРИТЬ ОШИБКИ';
    if (widget.source.isDraft) return 'К ОТСЕВУ ТЕМ 5 → 1';
    if (_isParty) {
      return switch (_partyMode) {
        DuelInputMode.singleDevice => 'НАЧАТЬ MELODUEL',
        DuelInputMode.wifiBuzzers => 'ПОДКЛЮЧИТЬ КНОПКИ (QR)',
        DuelInputMode.wifiArena => 'ОТКРЫТЬ КВИЗ-АРЕНУ (QR)',
      };
    }
    return 'НАЧАТЬ • ${_soloFormat.title.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final baseFill = Color.alphaBlend(t.surface, t.bgPrimary);
    final radius = widget.isDesktopDialog
        ? BorderRadius.circular(22)
        : const BorderRadius.vertical(top: Radius.circular(24));

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: baseFill.withValues(alpha: 0.96),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: t.cardBorder, width: 1.0),
          ),
          child: Stack(
            children: [
              // Тонкая размытая обложка темы в верхней части окна
              if (widget.source.coverUrl != null && widget.source.coverUrl!.isNotEmpty)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 150,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.18,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: Image.network(
                          widget.source.coverUrl!,
                          fit: BoxFit.cover,
                          cacheWidth: 200,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!widget.isDesktopDialog)
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        18,
                        widget.isDesktopDialog ? 18 : 10,
                        18,
                        14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeader(t),
                          const SizedBox(height: 14),
                          if (!widget.source.isMistakes && !widget.source.isDraft) ...[
                            _buildAudienceSwitcher(t),
                            const SizedBox(height: 14),
                          ],
                          _buildModesGrid(t),
                          const SizedBox(height: 12),
                          GameSetupRulesSection(
                            isParty: _isParty,
                            isMistakes: widget.source.isMistakes,
                            soloFormat: _soloFormat,
                            partyMode: _partyMode,
                            partyBlitz: _partyBlitz,
                            clipMode: _clipMode,
                            endCondition: _endCondition,
                            trackLimit: _trackLimit,
                            timeLimitSeconds: _timeLimitSeconds,
                            answerStyle: _answerStyle,
                            showAdvanced: _showAdvanced,
                            p1Controller: _p1Ctrl,
                            p2Controller: _p2Ctrl,
                            onClipModeChanged: (m) => setState(() => _clipMode = m),
                            onPartyBlitzChanged: (b) => setState(() => _partyBlitz = b),
                            onEndConditionChanged: (e) => setState(() => _endCondition = e),
                            onTrackLimitChanged: (c) => setState(() => _trackLimit = c),
                            onTimeLimitChanged: (sec) =>
                                setState(() => _timeLimitSeconds = sec),
                            onAnswerStyleChanged: (st) =>
                                setState(() => _answerStyle = st),
                            onToggleAdvanced: () =>
                                setState(() => _showAdvanced = !_showAdvanced),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: t.accentGradient,
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: t.accentShadow,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _onStartPressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: Icon(
                            _isParty && _partyMode != DuelInputMode.singleDevice
                                ? Icons.qr_code_2_rounded
                                : Icons.play_arrow_rounded,
                            size: 22,
                          ),
                          label: Text(
                            _ctaLabel(),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppThemeTokens t) {
    final pl = widget.source.playlist;
    return Row(
      children: [
        _TopicThumb(source: widget.source, tokens: t),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.source.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.source.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        if (pl != null) ...[
          ListenableBuilder(
            listenable: FavoritesStore.instance,
            builder: (_, __) {
              final fav = FavoritesStore.instance.isFavorite(pl);
              return IconButton(
                tooltip: fav ? 'Убрать из избранного' : 'В избранное',
                visualDensity: VisualDensity.compact,
                onPressed: () => FavoritesStore.instance.toggle(pl),
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: fav ? const Color(0xFFFFB800) : t.textSecondary,
                  size: 21,
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Посмотреть треки',
            visualDensity: VisualDensity.compact,
            onPressed: () => PlaylistTracksSheet.show(
              context,
              playlist: pl,
              registry: widget.registry,
            ),
            icon: Icon(Icons.queue_music_rounded, color: t.textSecondary, size: 21),
          ),
        ],
        if (widget.isDesktopDialog)
          IconButton(
            tooltip: 'Закрыть',
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: t.textSecondary, size: 20),
          ),
      ],
    );
  }

  Widget _buildAudienceSwitcher(AppThemeTokens t) {
    final trackFill = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.05),
      t.bgSecondary,
    );

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackFill,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: t.cardBorder, width: 1.0),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: _isParty ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: t.accentGradient,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _SwitchTab(
                  icon: Icons.person_rounded,
                  label: 'Один (Соло)',
                  active: !_isParty,
                  tokens: t,
                  onTap: () => setState(() => _isParty = false),
                ),
              ),
              Expanded(
                child: _SwitchTab(
                  icon: Icons.groups_rounded,
                  label: 'Компания (2–6)',
                  active: _isParty,
                  tokens: t,
                  onTap: () => setState(() => _isParty = true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModesGrid(AppThemeTokens t) {
    if (widget.source.isMistakes) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFA855F7).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFA855F7).withValues(alpha: 0.5),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.psychology_rounded, color: Color(0xFFA855F7), size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Тренировка промахов',
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Угаданные песни автоматически исчезают из копилки ошибок',
                    style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: _isParty ? _buildPartyTiles(t) : _buildSoloTiles(t),
    );
  }

  Widget _buildSoloTiles(AppThemeTokens t) {
    const items = [
      (GameFormat.classic, Icons.music_note_rounded, 'Классика', 'Отрывки 1–5с и Припев', Color(0xFF38BDF8)),
      (GameFormat.blitz, Icons.bolt_rounded, 'Блиц', 'На скорость с таймером', Color(0xFFFFB800)),
      (GameFormat.survival, Icons.favorite_rounded, 'Выживание', '3 жизни и ускорение', Color(0xFFFF5E73)),
      (GameFormat.guessYear, Icons.calendar_month_rounded, 'Угадай год', 'Шкала 1960–2026', Color(0xFF22C55E)),
    ];

    return Column(
      key: const ValueKey('solo_tiles'),
      children: [
        Row(
          children: [
            Expanded(child: _soloTile(t, items[0])),
            const SizedBox(width: 8),
            Expanded(child: _soloTile(t, items[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _soloTile(t, items[2])),
            const SizedBox(width: 8),
            Expanded(child: _soloTile(t, items[3])),
          ],
        ),
      ],
    );
  }

  Widget _soloTile(
    AppThemeTokens t,
    (GameFormat, IconData, String, String, Color) item,
  ) {
    final selected = _soloFormat == item.$1;
    return _ModeOptionTile(
      icon: item.$2,
      title: item.$3,
      subtitle: item.$4,
      accent: item.$5,
      selected: selected,
      tokens: t,
      onTap: () => setState(() => _soloFormat = item.$1),
    );
  }

  Widget _buildPartyTiles(AppThemeTokens t) {
    return Column(
      key: const ValueKey('party_tiles'),
      children: [
        Row(
          children: [
            Expanded(
              child: _ModeOptionTile(
                icon: Icons.smartphone_rounded,
                title: 'Дуэль (1 экран)',
                subtitle: '180° телефон / клавиши ПК',
                accent: const Color(0xFFFF5E73),
                selected: _partyMode == DuelInputMode.singleDevice,
                tokens: t,
                onTap: () => setState(() => _partyMode = DuelInputMode.singleDevice),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModeOptionTile(
                icon: Icons.touch_app_rounded,
                title: 'Кнопки Wi-Fi',
                subtitle: '2–6 команд по QR-коду',
                accent: const Color(0xFF38BDF8),
                selected: _partyMode == DuelInputMode.wifiBuzzers,
                tokens: t,
                onTap: () => setState(() => _partyMode = DuelInputMode.wifiBuzzers),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _ModeOptionTile(
          icon: Icons.groups_rounded,
          title: 'Квиз-арена (Kahoot по Wi-Fi)',
          subtitle: '2–6 команд одновременно отвечают на 4 варианта со своих смартфонов',
          accent: const Color(0xFF22C55E),
          selected: _partyMode == DuelInputMode.wifiArena,
          tokens: t,
          onTap: () => setState(() {
            _partyMode = DuelInputMode.wifiArena;
            if (_answerStyle == AnswerStyle.verbal) {
              _answerStyle = AnswerStyle.fourOptions;
            }
          }),
        ),
      ],
    );
  }
}

class _TopicThumb extends StatelessWidget {
  const _TopicThumb({required this.source, required this.tokens});

  final GameTopicSource source;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);
    if (source.playlist != null) {
      final url = source.playlist!.coverUrl;
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: 54,
          height: 54,
          child: (url != null && url.isNotEmpty)
              ? Image.network(
                  url,
                  fit: BoxFit.cover,
                  cacheWidth: 160,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) =>
                      PresetCoverBackdrop(playlist: source.playlist!, compact: true),
                )
              : PresetCoverBackdrop(playlist: source.playlist!, compact: true),
        ),
      );
    }

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        gradient: tokens.accentGradient,
        borderRadius: radius,
      ),
      child: Icon(source.special!.icon, color: Colors.white, size: 26),
    );
  }
}

class _SwitchTab extends StatelessWidget {
  const _SwitchTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : tokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : tokens.textSecondary,
                fontSize: 13,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOptionTile extends StatefulWidget {
  const _ModeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final bool selected;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_ModeOptionTile> createState() => _ModeOptionTileState();
}

class _ModeOptionTileState extends State<_ModeOptionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = Color.alphaBlend(
      widget.selected
          ? widget.accent.withValues(alpha: 0.18)
          : Colors.white.withValues(alpha: _hovered ? 0.06 : 0.03),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: widget.selected
                  ? widget.accent
                  : (_hovered ? Colors.white.withValues(alpha: 0.25) : t.cardBorder),
              width: widget.selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: widget.selected ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: 11,
                        height: 1.18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
