import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/match_config.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../widgets/themed_background.dart';
import 'duel_draft_screen.dart';
import 'duel_screen.dart';

class DuelLobbyScreen extends StatefulWidget {
  const DuelLobbyScreen({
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
  State<DuelLobbyScreen> createState() => _DuelLobbyScreenState();
}

class _DuelLobbyScreenState extends State<DuelLobbyScreen> {
  final _p1Ctrl = TextEditingController(text: 'Игрок 1');
  final _p2Ctrl = TextEditingController(text: 'Игрок 2');

  late DuelThemeSource _themeSource;
  bool _isBlitz = false;
  MatchEndCondition _endCondition = MatchEndCondition.byTracks;
  int _trackLimit = 10;
  int _timeLimitSeconds = 180;
  AnswerStyle _answerStyle = AnswerStyle.fourOptions;

  @override
  void initState() {
    super.initState();
    _themeSource = widget.initialPlaylist != null
        ? DuelThemeSource.selected
        : DuelThemeSource.draft5to1;
    _trackLimit = widget.settings.tracksPerRound > 0 ? widget.settings.tracksPerRound : 10;
  }

  @override
  void dispose() {
    _p1Ctrl.dispose();
    _p2Ctrl.dispose();
    super.dispose();
  }

  void _startDuel() {
    final p1Name = _p1Ctrl.text.trim().isEmpty ? 'Игрок 1' : _p1Ctrl.text.trim();
    final p2Name = _p2Ctrl.text.trim().isEmpty ? 'Игрок 2' : _p2Ctrl.text.trim();

    final config = DuelConfig(
      playlist: _themeSource == DuelThemeSource.selected ? widget.initialPlaylist : null,
      themeSource: _themeSource,
      isBlitz: _isBlitz,
      clipMode: widget.initialMode,
      endCondition: _isBlitz ? MatchEndCondition.byTime : _endCondition,
      trackLimit: _trackLimit,
      timeLimitSeconds: _timeLimitSeconds,
      answerStyle: _answerStyle,
      player1Name: p1Name,
      player2Name: p2Name,
    );

    if (_themeSource == DuelThemeSource.draft5to1) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => DuelDraftScreen(
          config: config,
          settings: widget.settings,
          registry: widget.registry,
        ),
      ));
      return;
    }

    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => DuelScreen(
        config: config,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final showTimer = _isBlitz || _endCondition == MatchEndCondition.byTime;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('MeloDuel — Настройка')),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ThemedCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Игроки',
                                  style: TextStyle(
                                      color: t.textPrimary, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _p1Ctrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Красный',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _p2Ctrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Синий',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ThemedCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Выбор темы',
                                  style: TextStyle(
                                      color: t.textPrimary, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: DuelThemeSource.values.map((src) {
                                  final disabled = src == DuelThemeSource.selected &&
                                      widget.initialPlaylist == null;
                                  return ChoiceChip(
                                    label: Text(src.title),
                                    selected: _themeSource == src,
                                    onSelected: disabled
                                        ? null
                                        : (_) => setState(() => _themeSource = src),
                                  );
                                }).toList(),
                              ),
                              if (_themeSource == DuelThemeSource.selected &&
                                  widget.initialPlaylist != null) ...[
                                const SizedBox(height: 6),
                                Text('Плейлист: ${widget.initialPlaylist!.title}',
                                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
                              ],
                              if (_themeSource == DuelThemeSource.draft5to1) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Выпадут 5 случайных тем — вы по очереди уберёте лишние до одной.',
                                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ThemedCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Блиц-дуэль на время'),
                                subtitle: Text(
                                  'Ускоренный темп с общим таймером раунда',
                                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                                ),
                                value: _isBlitz,
                                onChanged: (v) => setState(() => _isBlitz = v),
                              ),
                              if (!_isBlitz) ...[
                                const SizedBox(height: 6),
                                SegmentedButton<MatchEndCondition>(
                                  segments: MatchEndCondition.values
                                      .map((e) => ButtonSegment(value: e, label: Text(e.title)))
                                      .toList(),
                                  selected: {_endCondition},
                                  onSelectionChanged: (s) =>
                                      setState(() => _endCondition = s.first),
                                ),
                              ],
                              const SizedBox(height: 10),
                              if (showTimer)
                                Wrap(
                                  spacing: 8,
                                  children: [60, 120, 180, 300].map((sec) {
                                    return ChoiceChip(
                                      label: Text('${sec ~/ 60} мин'),
                                      selected: _timeLimitSeconds == sec,
                                      onSelected: (_) => setState(() => _timeLimitSeconds = sec),
                                    );
                                  }).toList(),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  children: [5, 10, 15, 20].map((cnt) {
                                    return ChoiceChip(
                                      label: Text('$cnt треков'),
                                      selected: _trackLimit == cnt,
                                      onSelected: (_) => setState(() => _trackLimit = cnt),
                                    );
                                  }).toList(),
                                ),
                              const SizedBox(height: 12),
                              Text('Формат ответа',
                                  style: TextStyle(color: t.textSecondary, fontSize: 12)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: AnswerStyle.values.map((st) {
                                  return ChoiceChip(
                                    label: Text(st.title),
                                    selected: _answerStyle == st,
                                    onSelected: (_) => setState(() => _answerStyle = st),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _startDuel,
                        style: FilledButton.styleFrom(
                          backgroundColor: t.accentPrimary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        icon: const Icon(Icons.sports_esports_rounded),
                        label: Text(
                          _themeSource == DuelThemeSource.draft5to1
                              ? 'ПЕРЕЙТИ К ОТСЕВУ 5 → 1'
                              : 'НАЧАТЬ MELODUEL',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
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
}
