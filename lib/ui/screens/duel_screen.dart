import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/duel_state.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/engine/duel_controller.dart';
import '../widgets/duel_center_strip.dart';
import '../widgets/duel_player_panel.dart';
import '../widgets/themed_background.dart';
import 'duel_result_screen.dart';

class DuelScreen extends StatefulWidget {
  const DuelScreen({
    super.key,
    required this.config,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  late final DuelController _ctrl;
  bool _openedResult = false;

  @override
  void initState() {
    super.initState();
    _ctrl = DuelController(
      config: widget.config,
      settings: widget.settings,
      registry: widget.registry,
    )..addListener(_onChanged);
    HardwareKeyboard.instance.addHandler(_onGlobalKey);
    _ctrl.start();
  }

  bool _onGlobalKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final label = event.logicalKey.keyLabel.trim().toUpperCase();
    if (label.isEmpty) return false;

    if (label == widget.settings.duelPlayer1Key.toUpperCase()) {
      _ctrl.buzz(DuelPlayerId.p1);
      return true;
    }
    if (label == widget.settings.duelPlayer2Key.toUpperCase()) {
      _ctrl.buzz(DuelPlayerId.p2);
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.space &&
        _ctrl.phase == DuelPhase.revealed) {
      _ctrl.nextRoundNow();
      return true;
    }
    return false;
  }

  void _onChanged() {
    if (!mounted) return;
    if (_ctrl.phase == DuelPhase.finished && !_openedResult) {
      _openedResult = true;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => DuelResultScreen(
          title: _ctrl.resolvedTitle,
          config: widget.config,
          p1: _ctrl.p1,
          p2: _ctrl.p2,
          onRematch: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
            builder: (_) => DuelScreen(
              config: widget.config,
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

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onGlobalKey);
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final isDesktopSplit = Platform.isWindows || MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: _ctrl.phase == DuelPhase.loadingPool
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: t.accentPrimary),
                      const SizedBox(height: 14),
                      Text('Готовим MeloDuel...', style: TextStyle(color: t.textSecondary)),
                    ],
                  ),
                )
              : _ctrl.phase == DuelPhase.error
                  ? _errorView(t)
                  : (isDesktopSplit ? _buildDesktopSplit(t) : _buildMobileSplit(t)),
        ),
      ),
    );
  }

  Widget _buildDesktopSplit(AppThemeTokens t) {
    return Column(
      children: [
        DuelCenterStrip(controller: _ctrl, onExit: () => Navigator.of(context).pop()),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _panel(DuelPlayerId.p1, const Color(0xFFFF5E73), true)),
              Container(width: 1.5, color: t.cardBorder),
              Expanded(child: _panel(DuelPlayerId.p2, const Color(0xFF38BDF8), true)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileSplit(AppThemeTokens t) {
    final topPanel = _panel(DuelPlayerId.p2, const Color(0xFF38BDF8), false);
    return Column(
      children: [
        Expanded(
          child: widget.settings.duelFlipTopAndroid
              ? Transform.rotate(angle: pi, child: topPanel)
              : topPanel,
        ),
        DuelCenterStrip(controller: _ctrl, onExit: () => Navigator.of(context).pop()),
        Expanded(child: _panel(DuelPlayerId.p1, const Color(0xFFFF5E73), false)),
      ],
    );
  }

  Widget _panel(DuelPlayerId id, Color color, bool showKeyHint) {
    return DuelPlayerPanel(
      controller: _ctrl,
      playerId: id,
      accentColor: color,
      showKeyHint: showKeyHint,
      keyLabel: id == DuelPlayerId.p1
          ? widget.settings.duelPlayer1Key
          : widget.settings.duelPlayer2Key,
      showCovers: widget.settings.showOptionCovers,
      largeFont: widget.settings.largeAnswerFont,
    );
  }

  Widget _errorView(AppThemeTokens t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ThemedCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: t.danger, size: 42),
              const SizedBox(height: 10),
              Text(_ctrl.errorMessage ?? 'Ошибка запуска дуэли',
                  textAlign: TextAlign.center, style: TextStyle(color: t.textPrimary)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Назад'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
