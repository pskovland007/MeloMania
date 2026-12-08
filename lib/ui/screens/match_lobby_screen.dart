import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../widgets/lobby_rules_card.dart';
import '../widgets/themed_background.dart';
import 'quiz_screen.dart';

class MatchLobbyScreen extends StatefulWidget {
  const MatchLobbyScreen({
    super.key,
    required this.initialPlaylist,
    required this.initialMode,
    required this.settings,
    required this.registry,
  });

  final PlaylistModel? initialPlaylist;
  final QuizMode initialMode;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<MatchLobbyScreen> createState() => _MatchLobbyScreenState();
}

class _MatchLobbyScreenState extends State<MatchLobbyScreen> {
  GameFormat _format = GameFormat.classic;
  late QuizMode _clipMode;
  MatchEndCondition _endCondition = MatchEndCondition.byTracks;
  late int _trackLimit;
  int _timeLimitSeconds = 180;
  AnswerStyle _answerStyle = AnswerStyle.fourOptions;
  bool _useRandomTheme = false;

  @override
  void initState() {
    super.initState();
    _clipMode = widget.initialMode;
    _trackLimit = widget.settings.tracksPerRound;
    _useRandomTheme = widget.initialPlaylist == null;
  }

  void _startMatch() {
    final config = MatchConfig(
      playlist: _useRandomTheme ? null : widget.initialPlaylist,
      format: _format,
      clipMode: _clipMode,
      endCondition: _format == GameFormat.blitz
          ? MatchEndCondition.byTime
          : _endCondition,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle,
      isRandomTheme: _useRandomTheme,
    );
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => QuizScreen(
        config: config,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Настройка матча')),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  Expanded(
                    child: isWide
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: SingleChildScrollView(child: _leftColumn(t))),
                                const SizedBox(width: 14),
                                Expanded(child: SingleChildScrollView(child: _rightColumn())),
                              ],
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _leftColumn(t),
                              const SizedBox(height: 14),
                              _rightColumn(),
                            ],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _startMatch,
                        style: FilledButton.styleFrom(
                          backgroundColor: t.accentPrimary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text(
                          'НАЧАТЬ ИГРУ',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _leftColumn(AppThemeTokens t) {
    return Column(
      children: [
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Режим игры',
                  style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...GameFormat.values.map((f) {
                final selected = _format == f;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => _format = f),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? t.accentPrimary.withValues(alpha: 0.16)
                            : t.bgPrimary.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? t.accentPrimary : t.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: selected ? t.accentPrimary : t.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.title,
                                    style: TextStyle(
                                        color: t.textPrimary, fontWeight: FontWeight.w700)),
                                Text(f.description,
                                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        if (_format != GameFormat.roulette) ...[
          const SizedBox(height: 14),
          ThemedCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Случайная популярная тема'),
              subtitle: Text(
                _useRandomTheme
                    ? 'Подберётся автоматически из 36 тем'
                    : 'Выбрано: ${widget.initialPlaylist?.title ?? '—'}',
                style: TextStyle(color: t.textSecondary, fontSize: 12),
              ),
              value: _useRandomTheme,
              onChanged: widget.initialPlaylist == null
                  ? null
                  : (v) => setState(() => _useRandomTheme = v),
            ),
          ),
        ],
      ],
    );
  }

  Widget _rightColumn() {
    return LobbyRulesCard(
      format: _format,
      clipMode: _clipMode,
      endCondition: _endCondition,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle,
      onClipModeChanged: (m) => setState(() => _clipMode = m),
      onEndConditionChanged: (e) => setState(() => _endCondition = e),
      onTrackLimitChanged: (c) => setState(() => _trackLimit = c),
      onTimeLimitChanged: (s) => setState(() => _timeLimitSeconds = s),
      onAnswerStyleChanged: (a) => setState(() => _answerStyle = a),
    );
  }
}
