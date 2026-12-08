import 'package:flutter/material.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/quiz_mode.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/engine/quiz_controller.dart';
import '../widgets/quiz_options_grid.dart';
import '../widgets/quiz_reveal_card.dart';
import '../widgets/quiz_top_bar.dart';
import '../widgets/themed_background.dart';
import '../widgets/visualizers/theme_visualizer.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.playlist,
    required this.mode,
    required this.settings,
    required this.registry,
  });

  final PlaylistModel playlist;
  final QuizMode mode;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final QuizController _ctrl;
  bool _openedResult = false;

  @override
  void initState() {
    super.initState();
    _ctrl = QuizController(
      playlist: widget.playlist,
      mode: widget.mode,
      settings: widget.settings,
      registry: widget.registry,
    )..addListener(_onChanged);
    _ctrl.start();
  }

  void _onChanged() {
    if (!mounted) return;
    if (_ctrl.phase == QuizPhase.finished && !_openedResult) {
      _openedResult = true;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          playlist: widget.playlist,
          mode: widget.mode,
          score: _ctrl.stats.score,
          correctCount: _ctrl.stats.correctCount,
          answeredCount: _ctrl.stats.answeredCount,
          bestStreak: _ctrl.stats.bestStreak,
          maniaActivations: _ctrl.stats.maniaActivations,
          onPlayAgain: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => QuizScreen(
                playlist: widget.playlist,
                mode: widget.mode,
                settings: widget.settings,
                registry: widget.registry,
              ),
            ),
          ),
        ),
      ));
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final roundText = _ctrl.currentQuestion?.roundLabel ?? 'Подготовка';
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    QuizTopBar(
                      title: widget.playlist.title,
                      subtitle: '$roundText • ${widget.mode.title}',
                      score: _ctrl.stats.score,
                      streak: _ctrl.stats.currentStreak,
                      onBack: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: _body(t)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(AppThemeTokens t) {
    if (_ctrl.phase == QuizPhase.loadingPool || _ctrl.phase == QuizPhase.loadingTrack) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: t.accentPrimary),
            const SizedBox(height: 14),
            Text(
              _ctrl.phase == QuizPhase.loadingPool
                  ? 'Загружаем треки категории...'
                  : 'Готовим следующий отрывок...',
              style: TextStyle(color: t.textSecondary),
            ),
          ],
        ),
      );
    }
    if (_ctrl.phase == QuizPhase.error) {
      return Center(
        child: ThemedCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: t.danger, size: 42),
              const SizedBox(height: 10),
              Text(_ctrl.errorMessage ?? 'Ошибка запуска раунда',
                  textAlign: TextAlign.center, style: TextStyle(color: t.textPrimary)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Вернуться к категориям'),
              ),
            ],
          ),
        ),
      );
    }

    final q = _ctrl.currentQuestion;
    if (q == null) return const SizedBox.shrink();
    final revealed = _ctrl.phase == QuizPhase.revealed;
    final status = _ctrl.isAudioPlaying
        ? 'Слушаем (${widget.mode.title})...'
        : (revealed ? 'Правильный ответ' : 'Выбирай вариант!');

    return Column(
      children: [
        ThemedCard(
          highlightBorder: _ctrl.stats.isManiaActive,
          padding: const EdgeInsets.all(18),
          child: revealed
              ? QuizRevealCard(
                  track: q.targetTrack,
                  isCorrect: _ctrl.lastAnswerCorrect ?? false,
                  breakdown: _ctrl.stats.lastBreakdown,
                )
              : ThemeVisualizer(
                  isPlaying: _ctrl.isAudioPlaying,
                  progress: _ctrl.clipProgress,
                  isMania: _ctrl.stats.isManiaActive,
                  fullAnimations: widget.settings.fullEqualizerAnimations,
                  statusLabel: status,
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (!revealed)
              OutlinedButton.icon(
                onPressed: _ctrl.isAudioPlaying ? null : _ctrl.replayClip,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text(_ctrl.usedReplay ? 'Повторить ещё' : 'Повторить отрывок'),
              ),
            if (revealed)
              FilledButton.icon(
                onPressed: _ctrl.nextRound,
                style: FilledButton.styleFrom(
                  backgroundColor: t.accentPrimary,
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Следующий трек', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            const Spacer(),
            if (_ctrl.isInfinite && _ctrl.stats.answeredCount > 0)
              TextButton.icon(
                onPressed: _ctrl.finishEarly,
                icon: const Icon(Icons.flag_rounded, size: 18),
                label: const Text('Завершить'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: QuizOptionsGrid(
            question: q,
            revealed: revealed,
            selectedOptionIndex: _ctrl.selectedOptionIndex,
            largeFont: widget.settings.largeAnswerFont,
            onSelect: _ctrl.submitAnswer,
          ),
        ),
      ],
    );
  }
}
