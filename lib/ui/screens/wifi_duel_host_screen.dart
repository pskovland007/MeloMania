import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/duel_state.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/engine/duel_controller.dart';
import '../../game/wifi/wifi_buzzer_server.dart';
import '../widgets/dynamic_cover_backdrop.dart';
import '../widgets/themed_background.dart';
import '../widgets/visualizers/theme_visualizer.dart';
import '../widgets/wifi_host_controls.dart';
import 'duel_result_screen.dart';

class WifiDuelHostScreen extends StatefulWidget {
  const WifiDuelHostScreen({
    super.key,
    required this.config,
    required this.server,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final WifiBuzzerServer server;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<WifiDuelHostScreen> createState() => _WifiDuelHostScreenState();
}

class _WifiDuelHostScreenState extends State<WifiDuelHostScreen> {
  late final DuelController _ctrl;
  bool _openedResult = false;
  bool _transferredServer = false;
  bool _tvMode = false;

  @override
  void initState() {
    super.initState();
    _ctrl = DuelController(
      config: widget.config,
      settings: widget.settings,
      registry: widget.registry,
    )..addListener(_onStateChanged);

    widget.server
      ..onBuzz = _ctrl.buzz
      ..onAnswer = _ctrl.submitOption
      ..addListener(_onServerChanged);

    _ctrl.start();
  }

  void _onServerChanged() {
    if (mounted) setState(() {});
  }

  void _onStateChanged() {
    if (!mounted) return;
    _pushStateToPhones();

    if (_ctrl.phase == DuelPhase.finished && !_openedResult) {
      _openedResult = true;
      _transferredServer = true;
      widget.server.onBuzz = null;
      widget.server.onAnswer = null;

      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => DuelResultScreen(
          title: _ctrl.resolvedTitle,
          config: widget.config,
          p1: _ctrl.p1,
          p2: _ctrl.p2,
          onExit: () => widget.server.stop(),
          onRematch: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
            builder: (_) => WifiDuelHostScreen(
              config: widget.config,
              server: widget.server,
              settings: widget.settings,
              registry: widget.registry,
            ),
          )),
        ),
      ));
      return;
    }
    setState(() {});
  }

  void _pushStateToPhones() {
    final q = _ctrl.currentQuestion;
    final options = q == null
        ? const <Map<String, String>>[]
        : q.options.map((t) => {'title': t.title, 'artist': t.artist}).toList();

    widget.server.broadcastState({
      'phase': _ctrl.phase.name,
      'countdown': _ctrl.countdownValue,
      'p1Name': _ctrl.p1.name,
      'p2Name': _ctrl.p2.name,
      'p1Score': _ctrl.p1.score,
      'p2Score': _ctrl.p2.score,
      'activeResponder': _ctrl.activeResponder?.name ?? '',
      'answerStyle': widget.config.answerStyle.name,
      'answerProgress': _ctrl.answerProgress,
      'p1Locked': _ctrl.p1.lockedOutForTrack,
      'p2Locked': _ctrl.p2.lockedOutForTrack,
      'p1FreezeMs': _ctrl.p1.freezeRemainingMs,
      'p2FreezeMs': _ctrl.p2.freezeRemainingMs,
      'options': _ctrl.phase == DuelPhase.answering ? options : const [],
      'revealTitle': _ctrl.phase == DuelPhase.revealed ? (q?.targetTrack.title ?? '') : '',
      'revealArtist': _ctrl.phase == DuelPhase.revealed ? (q?.targetTrack.artist ?? '') : '',
      'outcome': _ctrl.lastOutcome?.message ?? '',
    });
  }

  @override
  void dispose() {
    widget.server.removeListener(_onServerChanged);
    _ctrl.removeListener(_onStateChanged);
    _ctrl.dispose();
    if (!_transferredServer) {
      widget.server.stop();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final roundText = _ctrl.currentQuestion?.roundLabel ?? 'Wi-Fi MeloDuel';
    final backdropCover = _ctrl.phase == DuelPhase.revealed
        ? _ctrl.currentQuestion?.targetTrack.coverUrl
        : null;

    return Scaffold(
      body: ThemedBackground(
        child: DynamicCoverBackdrop(
          coverUrl: backdropCover,
          intensity: _tvMode ? 0.34 : 0.28,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: _tvMode ? 1180 : 820),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    _tvMode ? 24 : 16,
                    10,
                    _tvMode ? 24 : 16,
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Выйти',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _ctrl.resolvedTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: _tvMode ? 19 : 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  _ctrl.timerLabel != null
                                      ? '$roundText • ${_ctrl.timerLabel}'
                                      : roundText,
                                  style: TextStyle(
                                    color: t.textSecondary,
                                    fontSize: _tvMode ? 14 : 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: _tvMode ? 'Обычный вид' : 'Режим Большой экран / ТВ',
                            onPressed: () => setState(() => _tvMode = !_tvMode),
                            icon: Icon(
                              _tvMode ? Icons.fullscreen_exit_rounded : Icons.tv_rounded,
                              color: _tvMode ? t.accentPrimary : null,
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton.filledTonal(
                            tooltip: 'Показать QR-код',
                            onPressed: () => WifiHostControls.showQrDialog(context, widget.server),
                            icon: const Icon(Icons.qr_code_2_rounded),
                          ),
                          const SizedBox(width: 6),
                          IconButton.filledTonal(
                            tooltip: _ctrl.isPaused ? 'Продолжить' : 'Пауза',
                            onPressed: _ctrl.togglePause,
                            icon: Icon(
                              _ctrl.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: _tvMode ? 16 : 12),
                      Row(
                        children: [
                          Expanded(
                            child: _teamScoreCard(
                              t,
                              stats: _ctrl.p1,
                              color: const Color(0xFFFF5E73),
                              connected: widget.server.p1Connected,
                              active: _ctrl.activeResponder == DuelPlayerId.p1,
                            ),
                          ),
                          SizedBox(width: _tvMode ? 16 : 10),
                          Expanded(
                            child: _teamScoreCard(
                              t,
                              stats: _ctrl.p2,
                              color: const Color(0xFF38BDF8),
                              connected: widget.server.p2Connected,
                              active: _ctrl.activeResponder == DuelPlayerId.p2,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: _tvMode ? 18 : 14),
                      Expanded(child: _stage(t)),
                      if (!_tvMode ||
                          _ctrl.phase == DuelPhase.verbalCheck ||
                          _ctrl.phase == DuelPhase.revealed) ...[
                        const SizedBox(height: 12),
                        WifiHostControls(controller: _ctrl),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _teamScoreCard(
    AppThemeTokens t, {
    required DuelPlayerStats stats,
    required Color color,
    required bool connected,
    required bool active,
  }) {
    return ThemedCard(
      highlightBorder: active,
      padding: EdgeInsets.symmetric(
        horizontal: _tvMode ? 20 : 14,
        vertical: _tvMode ? 16 : 12,
      ),
      child: Row(
        children: [
          Icon(
            connected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            size: _tvMode ? 22 : 18,
            color: connected ? t.success : t.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: _tvMode ? 20 : 13.5,
                  ),
                ),
                Text(
                  active
                      ? 'ОТВЕЧАЕТ!'
                      : (stats.lockedOutForTrack ? 'Промах' : 'Готов'),
                  style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 13 : 11),
                ),
              ],
            ),
          ),
          Text(
            '${stats.score}',
            style: TextStyle(
              color: t.textPrimary,
              fontSize: _tvMode ? 36 : 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stage(AppThemeTokens t) {
    final ph = _ctrl.phase;
    final q = _ctrl.currentQuestion;

    if (ph == DuelPhase.loadingPool || ph == DuelPhase.loadingTrack) {
      return Center(child: CircularProgressIndicator(color: t.accentPrimary));
    }
    if (ph == DuelPhase.error) {
      return Center(
        child: Text(_ctrl.errorMessage ?? 'Ошибка раунда',
            style: TextStyle(color: t.danger), textAlign: TextAlign.center),
      );
    }

    final coverSize = _tvMode ? 170.0 : 108.0;

    return ThemedCard(
      highlightBorder: ph == DuelPhase.answering || ph == DuelPhase.verbalCheck,
      padding: EdgeInsets.all(_tvMode ? 28 : 20),
      child: Center(
        child: switch (ph) {
          DuelPhase.countdown => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_ctrl.countdownValue}',
                  style: TextStyle(
                    color: t.warning,
                    fontSize: _tvMode ? 96 : 64,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Приготовьте кнопки!',
                  style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 20 : 15),
                ),
              ],
            ),
          DuelPhase.listening => Transform.scale(
              scale: _tvMode ? 1.2 : 1.0,
              child: ThemeVisualizer(
                isPlaying: _ctrl.isAudioPlaying,
                progress: (_ctrl.trackElapsedMs / 35000.0).clamp(0.0, 1.0),
                isMania: false,
                fullAnimations: widget.settings.fullEqualizerAnimations,
                statusLabel: _ctrl.isPaused ? 'Пауза' : 'Жмите кнопки на телефонах!',
              ),
            ),
          DuelPhase.answering || DuelPhase.verbalCheck => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, color: t.accentPrimary, size: _tvMode ? 64 : 46),
                const SizedBox(height: 10),
                Text(
                  'Отвечает ${_ctrl.statsOf(_ctrl.activeResponder!).name}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: _tvMode ? 32 : 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                if (ph == DuelPhase.answering)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _ctrl.answerProgress,
                      minHeight: _tvMode ? 12 : 8,
                      color: t.accentPrimary,
                      backgroundColor: t.cardBorder,
                    ),
                  )
                else if (_ctrl.verbalAnswerShown && q != null)
                  Text(
                    '${q.targetTrack.title} — ${q.targetTrack.artist}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: t.accentPrimary,
                      fontSize: _tvMode ? 24 : 17,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  Text(
                    'Ждём ответ вслух...',
                    style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 18 : 14),
                  ),
              ],
            ),
          DuelPhase.revealed when q != null => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _ctrl.lastOutcome?.message ?? '',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.accentPrimary,
                    fontSize: _tvMode ? 22 : 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (q.targetTrack.coverUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(
                        q.targetTrack.coverUrl!,
                        width: coverSize,
                        height: coverSize,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Text(
                  q.targetTrack.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: _tvMode ? 28 : 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  q.targetTrack.artist,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 19 : 14),
                ),
              ],
            ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}
