import 'dart:math';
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
import 'game_wizard_steps.dart';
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
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 720;

    if (isDesktop) {
      final fixedHeight = min(size.height - 48, 595.0).clamp(420.0, 595.0);
      return showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Настройка игры',
        barrierColor: Colors.black.withValues(alpha: 0.58),
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (ctx, _, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: 560,
              height: fixedHeight,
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
      barrierColor: Colors.black.withValues(alpha: 0.60),
      builder: (ctx) {
        final screenH = MediaQuery.sizeOf(ctx).height;
        final kb = MediaQuery.viewInsetsOf(ctx).bottom;
        final availH = max(380.0, screenH - kb - 36);
        final fixedH = min(availH, min(screenH * 0.78, 585.0));
        return Padding(
          padding: EdgeInsets.only(bottom: kb),
          child: SizedBox(
            height: fixedH,
            child: GameSetupSheet(
              source: source,
              settings: settings,
              registry: registry,
              isDesktopDialog: false,
            ),
          ),
        );
      },
    );
  }

  /// Турбо-старт (двойной клик на ПК, долгое нажатие на телефоне или кнопка ⚡ Быстро)
  static void turboLaunch(
    BuildContext context, {
    required GameTopicSource source,
    required SettingsStore settings,
    required ProviderRegistry registry,
  }) {
    final audience = source.isMistakes
        ? GameAudience.solo
        : (source.isDraft
            ? (GameAudience.fromName(settings.lastAudience) == GameAudience.teams
                ? GameAudience.teams
                : GameAudience.duel)
            : GameAudience.fromName(settings.lastAudience));
    final clipMode = QuizMode.values.firstWhere(
      (e) => e.name == settings.lastClipMode,
      orElse: () => QuizMode.intro3s,
    );
    final soloFormat = GameFormat.values.firstWhere(
      (e) => e.name == settings.lastSoloFormat && e != GameFormat.roulette,
      orElse: () => GameFormat.classic,
    );
    var partyMode = DuelInputMode.values.firstWhere(
      (e) => e.name == settings.lastPartyMode,
      orElse: () => DuelInputMode.singleDevice,
    );
    if (audience == GameAudience.teams && partyMode == DuelInputMode.singleDevice) {
      partyMode = DuelInputMode.wifiBuzzers;
    }
    final endCond = MatchEndCondition.values.firstWhere(
      (e) => e.name == settings.lastEndCondition,
      orElse: () => MatchEndCondition.byTracks,
    );
    final answerStyle = AnswerStyle.values.firstWhere(
      (e) => e.name == settings.lastAnswerStyle,
      orElse: () => AnswerStyle.fourOptions,
    );

    _navigateToMatch(
      Navigator.of(context),
      source: source,
      settings: settings,
      registry: registry,
      audience: audience,
      soloFormat: soloFormat,
      partyMode: partyMode,
      partyBlitz: settings.lastPartyBlitz,
      clipMode: clipMode,
      startFromChorus: settings.lastStartFromChorus,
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
    required GameAudience audience,
    required GameFormat soloFormat,
    required DuelInputMode partyMode,
    required bool partyBlitz,
    required QuizMode clipMode,
    required bool startFromChorus,
    required MatchEndCondition endCondition,
    required int trackLimit,
    required int timeLimitSeconds,
    required AnswerStyle answerStyle,
    required String p1Name,
    required String p2Name,
  }) {
    if (audience == GameAudience.solo || source.isMistakes) {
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
        startFromChorus: startFromChorus,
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

    final effectivePartyMode =
        audience == GameAudience.teams && partyMode == DuelInputMode.singleDevice
            ? DuelInputMode.wifiBuzzers
            : partyMode;

    final themeSrc = source.isDraft
        ? DuelThemeSource.draft5to1
        : (source.isRoulette
            ? DuelThemeSource.roulette
            : (source.isRandom
                ? DuelThemeSource.randomTheme
                : DuelThemeSource.selected));

    final effectiveStyle =
        effectivePartyMode == DuelInputMode.wifiArena && answerStyle == AnswerStyle.verbal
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
      startFromChorus: startFromChorus,
      inputMode: effectivePartyMode,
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
  static const _stepNames = ['Игроки', 'Режим', 'Длительность', 'Ответ'];

  late int _step; // 0..3
  bool _goingForward = true;

  late GameAudience _audience;
  late GameFormat _soloFormat;
  late DuelInputMode _partyMode;
  late bool _partyBlitz;
  late QuizMode _clipMode;
  late bool _startFromChorus;
  late MatchEndCondition _endCondition;
  late int _trackLimit;
  late int _timeLimitSeconds;
  late AnswerStyle _answerStyle;
  late final TextEditingController _p1Ctrl;
  late final TextEditingController _p2Ctrl;

  int get _minStep => widget.source.isMistakes ? 2 : 0;

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    _step = _minStep;

    if (widget.source.isMistakes) {
      _audience = GameAudience.solo;
    } else if (widget.source.isDraft) {
      final saved = GameAudience.fromName(s.lastAudience);
      _audience = saved == GameAudience.teams ? GameAudience.teams : GameAudience.duel;
    } else {
      _audience = GameAudience.fromName(s.lastAudience);
    }

    _soloFormat = GameFormat.values.firstWhere(
      (e) => e.name == s.lastSoloFormat && e != GameFormat.roulette,
      orElse: () => GameFormat.classic,
    );
    _partyMode = DuelInputMode.values.firstWhere(
      (e) => e.name == s.lastPartyMode,
      orElse: () => DuelInputMode.singleDevice,
    );
    if (_audience == GameAudience.teams && _partyMode == DuelInputMode.singleDevice) {
      _partyMode = DuelInputMode.wifiBuzzers;
    }
    _partyBlitz = s.lastPartyBlitz;
    _clipMode = QuizMode.values.firstWhere(
      (e) => e.name == s.lastClipMode,
      orElse: () => QuizMode.intro3s,
    );
    _startFromChorus = s.lastStartFromChorus;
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

  void _goToStep(int target) {
    final clamped = target.clamp(_minStep, 3);
    if (clamped == _step) return;
    setState(() {
      _goingForward = clamped > _step;
      _step = clamped;
    });
  }

  Future<void> _launchMatch() async {
    await widget.settings.saveLastGameSetup(
      audience: _audience.name,
      isParty: _audience != GameAudience.solo,
      soloFormat: _soloFormat.name,
      clipMode: _clipMode.name,
      startFromChorus: _startFromChorus,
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
      audience: _audience,
      soloFormat: _soloFormat,
      partyMode: _partyMode,
      partyBlitz: _partyBlitz,
      clipMode: _clipMode,
      startFromChorus: _startFromChorus,
      endCondition: _endCondition,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle,
      p1Name: _p1Ctrl.text,
      p2Name: _p2Ctrl.text,
    );
  }

  String _finalCtaLabel() {
    if (widget.source.isMistakes) return 'ПОВТОРИТЬ ОШИБКИ';
    if (widget.source.isDraft) return 'К ОТСЕВУ ТЕМ 5 → 1';
    if (_audience != GameAudience.solo) {
      return switch (_partyMode) {
        DuelInputMode.singleDevice => 'НАЧАТЬ MELODUEL',
        DuelInputMode.wifiBuzzers => 'ПОДКЛЮЧИТЬ КНОПКИ (QR)',
        DuelInputMode.wifiArena => 'ОТКРЫТЬ КВИЗ-АРЕНУ (QR)',
      };
    }
    return 'НАЧАТЬ • ${_soloFormat.title.toUpperCase()}';
  }

  String _summaryLine() {
    final parts = <String>[_audience.title];
    if (widget.source.isMistakes) {
      parts.add('Ошибки');
    } else if (_audience == GameAudience.solo) {
      parts.add(_soloFormat.title);
    } else {
      parts.add(_partyBlitz ? 'Блиц' : _partyMode.title);
    }
    if (_step >= 3) {
      if (_startFromChorus || _clipMode.isFlash) parts.add('Припев');
      final isTimed = (_audience == GameAudience.solo && _soloFormat == GameFormat.blitz) ||
          (_audience != GameAudience.solo && _partyBlitz) ||
          _endCondition == MatchEndCondition.byTime;
      if (_audience == GameAudience.solo && _soloFormat == GameFormat.survival) {
        parts.add('3 жизни');
      } else if (isTimed && !widget.source.isMistakes) {
        parts.add('${_timeLimitSeconds ~/ 60} мин');
      } else if (!widget.source.isMistakes) {
        parts.add(_trackLimit <= 0 ? '∞' : '$_trackLimit тр.');
      }
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final baseFill = Color.lerp(t.bgPrimary, t.bgSecondary, 0.55)!;
    final radius = widget.isDesktopDialog
        ? BorderRadius.circular(22)
        : const BorderRadius.vertical(top: Radius.circular(24));

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: baseFill.withValues(alpha: 0.97),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14), width: 1.0),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.source.coverUrl != null && widget.source.coverUrl!.isNotEmpty)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 140,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.16,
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
                children: [
                  if (!widget.isDesktopDialog)
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 2),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      widget.isDesktopDialog ? 16 : 8,
                      14,
                      10,
                    ),
                    child: Column(
                      children: [
                        _buildHeader(t),
                        const SizedBox(height: 12),
                        _buildStepper(t),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) {
                          final beginX = _goingForward ? 0.12 : -0.12;
                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: Offset(beginX, 0),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          );
                        },
                        child: _buildCurrentStep(),
                      ),
                    ),
                  ),
                  Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                  _buildFooter(t),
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
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.source.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _step == _minStep ? widget.source.subtitle : _summaryLine(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        if (_step < 3)
          Tooltip(
            message: 'Быстрый старт с прошлыми правилами',
            child: InkWell(
              onTap: _launchMatch,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: t.accentPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: t.accentPrimary.withValues(alpha: 0.55),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, size: 15, color: t.accentPrimary),
                    const SizedBox(width: 3),
                    Text(
                      'Быстро',
                      style: TextStyle(
                        color: t.accentPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (pl != null) ...[
          const SizedBox(width: 4),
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
                  size: 20,
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Список треков',
            visualDensity: VisualDensity.compact,
            onPressed: () => PlaylistTracksSheet.show(
              context,
              playlist: pl,
              registry: widget.registry,
            ),
            icon: Icon(Icons.queue_music_rounded, color: t.textSecondary, size: 20),
          ),
        ],
        if (widget.isDesktopDialog)
          IconButton(
            tooltip: 'Закрыть',
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: t.textSecondary, size: 19),
          ),
      ],
    );
  }

  Widget _buildStepper(AppThemeTokens t) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          Expanded(
            child: GestureDetector(
              onTap: i >= _minStep ? () => _goToStep(i) : null,
              child: Opacity(
                opacity: i < _minStep ? 0.35 : 1.0,
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: i <= _step ? t.accentGradient : null,
                        color: i <= _step ? null : Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${i + 1}. ${_stepNames[i]}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: i == _step
                            ? t.textPrimary
                            : (i < _step ? t.accentPrimary : t.textSecondary),
                        fontSize: 10.5,
                        fontWeight: i == _step ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (i < 3) const SizedBox(width: 6),
        ],
      ],
    );
  }

  Widget _buildCurrentStep() {
    return switch (_step) {
      0 => WizardStep1Audience(
          selected: _audience,
          allowSolo: !widget.source.isDraft,
          onSelect: (aud) {
            setState(() {
              _audience = aud;
              if (aud == GameAudience.teams && _partyMode == DuelInputMode.singleDevice) {
                _partyMode = DuelInputMode.wifiBuzzers;
              }
              _goingForward = true;
              _step = 1;
            });
          },
        ),
      1 => WizardStep2Mode(
          audience: _audience,
          soloFormat: _soloFormat,
          partyMode: _partyMode,
          partyBlitz: _partyBlitz,
          onSelectSolo: (fmt) {
            setState(() {
              _soloFormat = fmt;
              _goingForward = true;
              _step = 2;
            });
          },
          onSelectParty: (mode, blitz) {
            setState(() {
              _partyMode = mode;
              _partyBlitz = blitz;
              if (mode == DuelInputMode.wifiArena && _answerStyle == AnswerStyle.verbal) {
                _answerStyle = AnswerStyle.fourOptions;
              }
              _goingForward = true;
              _step = 2;
            });
          },
        ),
      2 => WizardStep3Duration(
          audience: _audience,
          isMistakes: widget.source.isMistakes,
          soloFormat: _soloFormat,
          partyBlitz: _partyBlitz,
          clipMode: _clipMode,
          startFromChorus: _startFromChorus,
          endCondition: _endCondition,
          trackLimit: _trackLimit,
          timeLimitSeconds: _timeLimitSeconds,
          onClipModeChanged: (m) => setState(() => _clipMode = m),
          onStartFromChorusChanged: (v) => setState(() => _startFromChorus = v),
          onEndConditionChanged: (e) => setState(() => _endCondition = e),
          onTrackLimitChanged: (c) => setState(() => _trackLimit = c),
          onTimeLimitChanged: (sec) => setState(() => _timeLimitSeconds = sec),
        ),
      _ => WizardStep4Answer(
          audience: _audience,
          soloFormat: _soloFormat,
          partyMode: _partyMode,
          isMistakes: widget.source.isMistakes,
          answerStyle: _answerStyle,
          p1Controller: _p1Ctrl,
          p2Controller: _p2Ctrl,
          onAnswerStyleChanged: (st) => setState(() => _answerStyle = st),
        ),
    };
  }

  Widget _buildFooter(AppThemeTokens t) {
    final canGoBack = _step > _minStep;
    final isLastStep = _step == 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      child: Row(
        children: [
          if (canGoBack) ...[
            SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => _goToStep(_step - 1),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16), width: 1.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Назад', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: SizedBox(
              height: 46,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: t.accentGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isLastStep ? t.accentShadow : null,
                ),
                child: ElevatedButton.icon(
                  onPressed: isLastStep ? _launchMatch : () => _goToStep(_step + 1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    isLastStep
                        ? (_audience != GameAudience.solo &&
                                _partyMode != DuelInputMode.singleDevice
                            ? Icons.qr_code_2_rounded
                            : Icons.play_arrow_rounded)
                        : Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isLastStep ? _finalCtaLabel() : 'ДАЛЕЕ',
                    style: const TextStyle(
                      fontSize: 14,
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
    );
  }
}

class _TopicThumb extends StatelessWidget {
  const _TopicThumb({required this.source, required this.tokens});

  final GameTopicSource source;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    if (source.playlist != null) {
      final url = source.playlist!.coverUrl;
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: 46,
          height: 46,
          child: (url != null && url.isNotEmpty)
              ? Image.network(
                  url,
                  fit: BoxFit.cover,
                  cacheWidth: 150,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) =>
                      PresetCoverBackdrop(playlist: source.playlist!, compact: true),
                )
              : PresetCoverBackdrop(playlist: source.playlist!, compact: true),
        ),
      );
    }

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        gradient: tokens.accentGradient,
        borderRadius: radius,
      ),
      child: Icon(source.special!.icon, color: Colors.white, size: 22),
    );
  }
}
