import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/engine/quiz_controller.dart';
import '../widgets/blitz_buzzer_panel.dart';
import '../widgets/dynamic_cover_backdrop.dart';
import '../widgets/quiz_action_row.dart';
import '../widgets/quiz_options_grid.dart';
import '../widgets/quiz_stage_deck.dart';
import '../widgets/quiz_top_bar.dart';
import '../widgets/themed_background.dart';
import '../widgets/verbal_answer_panel.dart';
import '../widgets/year_guess_panel.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.config,
    required this.settings,
    required this.registry,
  });

  final MatchConfig config;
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
      config: widget.config,
      settings: widget.settings,
      registry: widget.registry,
    )..addListener(_onChanged);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    _ctrl.start();
  }

  bool _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      if (_ctrl.phase == QuizPhase.blitzListening) {
        _ctrl.buzzBlitz();
        return true;
      }
      if (_ctrl.phase == QuizPhase.revealed) {
        _ctrl.nextRound();
        return true;
      }
      if (!_ctrl.isGuessYear &&
          widget.config.answerStyle == AnswerStyle.verbal &&
          (_ctrl.phase == QuizPhase.playingClip || _ctrl.phase == QuizPhase.awaitingAnswer)) {
        _ctrl.revealVerbalAnswer();
        return true;
      }
      return false;
    }

    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadAdd ||
        key == LogicalKeyboardKey.add) {
      if (_ctrl.canExtend) {
        _ctrl.extendClip();
        return true;
      }
      return false;
    }

    if (key == LogicalKeyboardKey.keyR) {
      if (!_ctrl.isBlitz && !_ctrl.isAudioPlaying && _ctrl.phase == QuizPhase.awaitingAnswer) {
        _ctrl.replayClip();
        return true;
      }
      return false;
    }

    if (!_ctrl.isGuessYear &&
        widget.config.answerStyle != AnswerStyle.verbal &&
        (_ctrl.phase == QuizPhase.playingClip || _ctrl.phase == QuizPhase.awaitingAnswer)) {
      final optionIdx = switch (key) {
        LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 || LogicalKeyboardKey.keyA => 0,
        LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2 || LogicalKeyboardKey.keyB => 1,
        LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3 || LogicalKeyboardKey.keyC => 2,
        LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4 || LogicalKeyboardKey.keyD => 3,
        _ => null,
      };
      final optionsLen = _ctrl.currentQuestion?.options.length ?? 0;
      if (optionIdx != null && optionIdx < optionsLen) {
        _ctrl.submitAnswer(optionIdx);
        return true;
      }
    }
    return false;
  }

  void _onChanged() {
    if (!mounted) return;
    if (_ctrl.phase == QuizPhase.finished && !_openedResult) {
      _openedResult = true;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          title: _ctrl.resolvedTitle,
          config: widget.config,
          score: _ctrl.stats.score,
          correctCount: _ctrl.stats.correctCount,
          answeredCount: _ctrl.stats.answeredCount,
          bestStreak: _ctrl.stats.bestStreak,
          maniaActivations: _ctrl.stats.maniaActivations,
          history: List.unmodifiable(_ctrl.stats.history),
          onPlayAgain: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => QuizScreen(
                config: widget.config,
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
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    super.dispose();
  }

  String _formatDeckTime() {
    if (_ctrl.phase == QuizPhase.revealed) return '';
    if (_ctrl.isBlitz) {
      final sec = (_ctrl.blitzElapsedMs / 1000.0).toStringAsFixed(1);
      return '${sec}с';
    }
    final totalMs = _ctrl.extensionsUsed > 0
        ? _ctrl.activeClipMode.extendStepMs
        : _ctrl.activeClipMode.clipDurationMs;
    final currentSec = ((totalMs * _ctrl.clipProgress) / 1000.0).toStringAsFixed(1);
    final totalSec = (totalMs / 1000.0).toStringAsFixed(1);
    return '$currentSec / ${totalSec}с';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final roundText = _ctrl.currentQuestion?.roundLabel ?? 'Подготовка';
    final sub = _ctrl.isBlitz
        ? '$roundText • Блиц'
        : (_ctrl.isGuessYear
            ? '$roundText • Угадай год'
            : '$roundText • ${_ctrl.activeClipMode.title}');
    final backdropCover = _ctrl.phase == QuizPhase.revealed
        ? _ctrl.currentQuestion?.targetTrack.coverUrl
        : null;

    return Scaffold(
      body: ThemedBackground(
        child: DynamicCoverBackdrop(
          coverUrl: backdropCover,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    children: [
                      QuizTopBar(
                        title: _ctrl.resolvedTitle,
                        subtitle: sub,
                        score: _ctrl.stats.score,
                        streak: _ctrl.stats.currentStreak,
                        timerLabel: _ctrl.timerLabel,
                        lowTime: _ctrl.isLowTime,
                        livesRemaining: _ctrl.isSurvival ? _ctrl.stats.livesRemaining : null,
                        maxLives: _ctrl.stats.maxLives,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 10),
                      Expanded(child: _body(t)),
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
                  ? 'Подбираем треки...'
                  : 'Загружаем следующий трек...',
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
                child: const Text('Вернуться'),
              ),
            ],
          ),
        ),
      );
    }

    final q = _ctrl.currentQuestion;
    if (q == null) return const SizedBox.shrink();
    final revealed = _ctrl.phase == QuizPhase.revealed;
    final status = _ctrl.phase == QuizPhase.blitzListening
        ? 'БЛИЦ • ЖМИ БЫСТРЕЕ!'
        : (_ctrl.isAudioPlaying
            ? 'СЛУШАЕМ ТРЕК'
            : (revealed
                ? 'ОТВЕТ РАСКРЫТ'
                : (_ctrl.isGuessYear ? 'ВЫБЕРИ ГОД РЕЛИЗА' : 'ТВОЙ ОТВЕТ!')));

    final modePill = _ctrl.stats.isManiaActive
        ? 'МАНИЯ ×2'
        : (_ctrl.isBlitz ? 'БЛИЦ' : _ctrl.activeClipMode.subtitle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizStageDeck(
          isPlaying: _ctrl.isAudioPlaying,
          revealed: revealed,
          progress: _ctrl.clipProgress,
          isMania: _ctrl.stats.isManiaActive,
          fullAnimations: widget.settings.fullEqualizerAnimations,
          statusLabel: status,
          modePill: modePill,
          timeBadge: _formatDeckTime(),
          track: q.targetTrack,
          lastAnswerCorrect: _ctrl.lastAnswerCorrect ?? false,
          breakdown: _ctrl.stats.lastBreakdown,
          isChorusStart: widget.config.effectiveStartFromChorus,
        ),
        const SizedBox(height: 10),
        QuizActionRow(controller: _ctrl),
        const SizedBox(height: 10),
        Expanded(child: _answerArea(revealed)),
      ],
    );
  }

  Widget _answerArea(bool revealed) {
    if (_ctrl.isGuessYear) {
      return YearGuessPanel(
        revealed: revealed,
        actualYear: _ctrl.currentQuestion!.targetTrack.releaseYear ?? 2000,
        submittedYear: _ctrl.submittedYear,
        onSubmit: _ctrl.submitYearGuess,
      );
    }
    if (_ctrl.phase == QuizPhase.blitzListening) {
      return BlitzBuzzerPanel(
        elapsedMs: _ctrl.blitzElapsedMs,
        isMania: _ctrl.stats.isManiaActive,
        onBuzz: _ctrl.buzzBlitz,
      );
    }
    if (widget.config.answerStyle == AnswerStyle.verbal && !revealed) {
      return VerbalAnswerPanel(
        track: _ctrl.currentQuestion!.targetTrack,
        answerRevealed: _ctrl.phase == QuizPhase.verbalReveal,
        onReveal: _ctrl.revealVerbalAnswer,
        onMarkResult: _ctrl.submitVerbalResult,
      );
    }
    return QuizOptionsGrid(
      question: _ctrl.currentQuestion!,
      revealed: revealed,
      selectedOptionIndex: _ctrl.selectedOptionIndex,
      largeFont: widget.settings.largeAnswerFont,
      showCovers: widget.settings.showOptionCovers,
      answerStyle: widget.config.answerStyle,
      onSelect: _ctrl.submitAnswer,
    );
  }
}
