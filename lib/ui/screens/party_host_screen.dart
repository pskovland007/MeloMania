import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/party_models.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/party/party_controller.dart';
import '../../game/party/party_wifi_server.dart';
import '../widgets/dynamic_cover_backdrop.dart';
import '../widgets/themed_background.dart';
import '../widgets/visualizers/theme_visualizer.dart';
import 'party_result_screen.dart';

class PartyHostScreen extends StatefulWidget {
  const PartyHostScreen({
    super.key,
    required this.config,
    required this.server,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final PartyWifiServer server;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<PartyHostScreen> createState() => _PartyHostScreenState();
}

class _PartyHostScreenState extends State<PartyHostScreen> {
  late final PartyController _ctrl;
  bool _openedResult = false;
  bool _transferredServer = false;
  bool _tvMode = false;

  @override
  void initState() {
    super.initState();
    _ctrl = PartyController(
      config: widget.config,
      server: widget.server,
      settings: widget.settings,
      registry: widget.registry,
    )..addListener(_onStateChanged);
    widget.server.addListener(_onServerChanged);
    _ctrl.start();
  }

  void _onServerChanged() {
    if (mounted) setState(() {});
  }

  void _onStateChanged() {
    if (!mounted) return;
    if (_ctrl.phase == PartyPhase.finished && !_openedResult) {
      _openedResult = true;
      _transferredServer = true;
      final board = _ctrl.sortedLeaderboard;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => PartyResultScreen(
          title: _ctrl.resolvedTitle,
          config: widget.config,
          leaderboard: board,
          onExit: () => widget.server.stop(),
          onRematch: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
            builder: (_) => PartyHostScreen(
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

  void _showQrDialog() {
    final t = AppThemeTokens.of(context);
    final url = widget.server.joinUrl;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Подключить команду по Wi-Fi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (url.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: QrImageView(data: url, size: 190),
              ),
            const SizedBox(height: 10),
            SelectableText(
              url,
              style: TextStyle(color: t.accentPrimary, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              Navigator.of(context).pop();
            },
            child: const Text('Копировать'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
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
    final roundText = _ctrl.currentQuestion?.roundLabel ??
        (_ctrl.isArena ? 'Квиз-арена' : 'Wi-Fi MeloDuel');
    final backdropCover = _ctrl.phase == PartyPhase.revealed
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
                constraints: BoxConstraints(maxWidth: _tvMode ? 1200 : 880),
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
                      _topBar(t, roundText),
                      SizedBox(height: _tvMode ? 14 : 10),
                      _leaderboardStrip(t),
                      SizedBox(height: _tvMode ? 16 : 12),
                      Expanded(child: _stage(t)),
                      const SizedBox(height: 12),
                      _controls(t),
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

  Widget _topBar(AppThemeTokens t, String roundText) {
    return Row(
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
          tooltip: 'QR-код подключения',
          onPressed: _showQrDialog,
          icon: const Icon(Icons.qr_code_2_rounded),
        ),
        const SizedBox(width: 6),
        IconButton.filledTonal(
          tooltip: _ctrl.isPaused ? 'Продолжить' : 'Пауза',
          onPressed: _ctrl.togglePause,
          icon: Icon(_ctrl.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
        ),
      ],
    );
  }

  Widget _leaderboardStrip(AppThemeTokens t) {
    final teams = _ctrl.sortedLeaderboard;
    if (teams.isEmpty) {
      return ThemedCard(
        padding: const EdgeInsets.all(10),
        child: Text(
          'Подключите команды через QR-код (кнопка справа вверху)',
          textAlign: TextAlign.center,
          style: TextStyle(color: t.textSecondary, fontSize: 12.5),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < teams.length; i++)
          _teamChip(t, i + 1, teams[i]),
      ],
    );
  }

  Widget _teamChip(AppThemeTokens t, int rank, PartyTeam team) {
    final isActive = _ctrl.activeResponderId == team.id;
    final showArenaCheck = _ctrl.isArena &&
        _ctrl.phase == PartyPhase.listening &&
        team.hasAnsweredRound;
    final showDelta = _ctrl.phase == PartyPhase.revealed && team.roundPointsDelta > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.symmetric(
        horizontal: _tvMode ? 14 : 10,
        vertical: _tvMode ? 10 : 7,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? team.color.withValues(alpha: 0.24)
            : t.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? team.color
              : (showArenaCheck ? t.success : team.color.withValues(alpha: 0.45)),
          width: isActive ? 2.0 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(team.emoji, style: TextStyle(fontSize: _tvMode ? 20 : 15)),
          const SizedBox(width: 6),
          Text(
            team.name,
            style: TextStyle(
              color: team.color,
              fontWeight: FontWeight.w800,
              fontSize: _tvMode ? 16 : 12.5,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${team.score}',
            style: TextStyle(
              color: t.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: _tvMode ? 19 : 14,
            ),
          ),
          if (showDelta) ...[
            const SizedBox(width: 5),
            Text(
              '+${team.roundPointsDelta}',
              style: TextStyle(
                color: t.success,
                fontWeight: FontWeight.w900,
                fontSize: _tvMode ? 14 : 11.5,
              ),
            ),
          ] else if (showArenaCheck) ...[
            const SizedBox(width: 5),
            Icon(Icons.check_circle_rounded, color: t.success, size: 15),
          ] else if (!team.connected) ...[
            const SizedBox(width: 5),
            Icon(Icons.wifi_off_rounded, color: t.textSecondary, size: 13),
          ],
        ],
      ),
    );
  }

  Widget _stage(AppThemeTokens t) {
    final ph = _ctrl.phase;
    final q = _ctrl.currentQuestion;
    if (ph == PartyPhase.loadingPool || ph == PartyPhase.loadingTrack) {
      return Center(child: CircularProgressIndicator(color: t.accentPrimary));
    }
    if (ph == PartyPhase.error) {
      return Center(
        child: Text(_ctrl.errorMessage ?? 'Ошибка раунда',
            style: TextStyle(color: t.danger), textAlign: TextAlign.center),
      );
    }

    final coverSize = _tvMode ? 164.0 : 104.0;

    return ThemedCard(
      highlightBorder: ph == PartyPhase.answering || ph == PartyPhase.verbalCheck,
      padding: EdgeInsets.all(_tvMode ? 26 : 18),
      child: Center(
        child: switch (ph) {
          PartyPhase.countdown => Column(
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
                  _ctrl.isArena ? 'Готовьтесь отвечать!' : 'Приготовьте кнопки!',
                  style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 20 : 15),
                ),
              ],
            ),
          PartyPhase.listening => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.scale(
                  scale: _tvMode ? 1.18 : 1.0,
                  child: ThemeVisualizer(
                    isPlaying: _ctrl.isAudioPlaying,
                    progress: _ctrl.activeProgress,
                    progressListenable: _ctrl.progressNotifier,
                    invertProgress: _ctrl.isArena,
                    isMania: false,
                    fullAnimations: widget.settings.fullEqualizerAnimations,
                    statusLabel: _ctrl.isPaused
                        ? 'Пауза'
                        : (_ctrl.isArena
                            ? 'Ответили: ${_ctrl.arenaAnsweredCount} / ${_ctrl.arenaExpectedCount}'
                            : 'Жмите кнопки на телефонах!'),
                  ),
                ),
                if (_ctrl.isArena) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ValueListenableBuilder<double>(
                      valueListenable: _ctrl.progressNotifier,
                      builder: (_, p, __) => LinearProgressIndicator(
                        value: p,
                        minHeight: _tvMode ? 12 : 8,
                        color: p > 0.25 ? t.accentPrimary : t.danger,
                        backgroundColor: t.cardBorder,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          PartyPhase.answering || PartyPhase.verbalCheck => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _ctrl.activeResponder?.emoji ?? '⚡',
                  style: TextStyle(fontSize: _tvMode ? 56 : 42),
                ),
                const SizedBox(height: 8),
                Text(
                  'Отвечает ${_ctrl.activeResponder?.name ?? ''}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ctrl.activeResponder?.color ?? t.textPrimary,
                    fontSize: _tvMode ? 32 : 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                if (ph == PartyPhase.answering)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ValueListenableBuilder<double>(
                      valueListenable: _ctrl.progressNotifier,
                      builder: (_, p, __) => LinearProgressIndicator(
                        value: p,
                        minHeight: _tvMode ? 12 : 8,
                        color: _ctrl.activeResponder?.color ?? t.accentPrimary,
                        backgroundColor: t.cardBorder,
                      ),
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
          PartyPhase.revealed when q != null => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _ctrl.outcomeMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.accentPrimary,
                    fontSize: _tvMode ? 22 : 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                if (q.targetTrack.coverUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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
                const SizedBox(height: 3),
                Text(
                  q.targetTrack.hasValidYear
                      ? '${q.targetTrack.artist} • ${q.targetTrack.releaseYear}'
                      : q.targetTrack.artist,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.textSecondary, fontSize: _tvMode ? 18 : 14),
                ),
              ],
            ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }

  Widget _controls(AppThemeTokens t) {
    final ph = _ctrl.phase;
    if (ph == PartyPhase.verbalCheck) {
      if (!_ctrl.verbalAnswerShown) {
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _ctrl.showVerbalAnswer,
            style: FilledButton.styleFrom(
              backgroundColor: t.accentPrimary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.visibility_rounded),
            label: const Text('Показать ответ ведущему',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        );
      }
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _ctrl.submitVerbalJudgment(false),
              style: FilledButton.styleFrom(
                backgroundColor: t.danger,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              label: const Text('Мимо', style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _ctrl.submitVerbalJudgment(true),
              style: FilledButton.styleFrom(
                backgroundColor: t.success,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.check_rounded, color: Colors.black),
              label: const Text('Угадал!',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      );
    }

    if (ph == PartyPhase.revealed) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _ctrl.nextRoundNow,
          style: FilledButton.styleFrom(
            backgroundColor: t.accentPrimary,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.skip_next_rounded),
          label: const Text('Следующий трек', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }

    if (_tvMode || _ctrl.isArena) return const SizedBox.shrink();

    // Резервные кнопки команд для режима Buzzers
    final teams = widget.server.teams;
    if (teams.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: teams.map((tm) {
        return OutlinedButton(
          onPressed: () => _ctrl.handleBuzz(tm.id),
          style: OutlinedButton.styleFrom(side: BorderSide(color: tm.color)),
          child: Text('${tm.emoji} ${tm.name}',
              style: TextStyle(color: tm.color, fontWeight: FontWeight.w800)),
        );
      }).toList(),
    );
  }
}
