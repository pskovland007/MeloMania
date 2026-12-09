import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/track_model.dart';
import '../../game/engine/score_calculator.dart';
import 'quiz_reveal_card.dart';
import 'visualizers/theme_visualizer.dart';

class QuizStageDeck extends StatefulWidget {
  const QuizStageDeck({
    super.key,
    required this.isPlaying,
    required this.revealed,
    required this.progress,
    required this.isMania,
    required this.fullAnimations,
    required this.statusLabel,
    required this.modePill,
    required this.timeBadge,
    required this.track,
    required this.lastAnswerCorrect,
    required this.breakdown,
  });

  final bool isPlaying;
  final bool revealed;
  final double progress;
  final bool isMania;
  final bool fullAnimations;
  final String statusLabel;
  final String modePill;
  final String timeBadge;
  final TrackModel track;
  final bool lastAnswerCorrect;
  final ScoreBreakdown? breakdown;

  @override
  State<QuizStageDeck> createState() => _QuizStageDeckState();
}

class _QuizStageDeckState extends State<QuizStageDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final baseFill = Color.alphaBlend(t.surface, t.bgSecondary);
    final radius = BorderRadius.circular(t.cardRadius + 2);
    final clamped = widget.progress.clamp(0.0, 1.0);

    final borderColor = widget.revealed
        ? (widget.lastAnswerCorrect ? t.success : t.danger).withValues(alpha: 0.72)
        : (widget.isMania
            ? t.accentPrimary.withValues(alpha: 0.85)
            : (widget.isPlaying
                ? t.accentPrimary.withValues(alpha: 0.45)
                : t.cardBorder));

    return SizedBox(
      height: 204,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        decoration: BoxDecoration(
          color: baseFill.withValues(alpha: 0.94),
          borderRadius: radius,
          border: Border.all(
            color: borderColor,
            width: widget.isMania || widget.revealed ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
            if (widget.isPlaying || widget.isMania)
              BoxShadow(
                color: t.accentPrimary.withValues(alpha: widget.isMania ? 0.24 : 0.12),
                blurRadius: widget.isMania ? 24 : 16,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(t.cardRadius + 1),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Живой сценический ореол за эквалайзером / обложкой
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final glowAlpha = widget.isPlaying
                      ? (widget.isMania ? 0.24 : 0.14) + _pulse.value * 0.08
                      : 0.06;
                  return IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, 0.1),
                          radius: 0.95,
                          colors: [
                            (widget.revealed
                                    ? (widget.lastAnswerCorrect ? t.success : t.danger)
                                    : t.accentPrimary)
                                .withValues(alpha: glowAlpha),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Размытая обложка внутри сцены при раскрытии ответа
              if (widget.revealed &&
                  widget.track.coverUrl != null &&
                  widget.track.coverUrl!.isNotEmpty)
                IgnorePointer(
                  child: Opacity(
                    opacity: 0.16,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Image.network(
                        widget.track.coverUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: 160,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),

              // Основной слой: верхняя статус-строка + эквалайзер / карточка ответа
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  children: [
                    _topDeckHeader(t),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.easeOutCubic,
                          child: widget.revealed
                              ? QuizRevealCard(
                                  key: const ValueKey('deck_reveal'),
                                  track: widget.track,
                                  isCorrect: widget.lastAnswerCorrect,
                                  breakdown: widget.breakdown,
                                )
                              : ThemeVisualizer(
                                  key: const ValueKey('deck_viz'),
                                  isPlaying: widget.isPlaying,
                                  progress: clamped,
                                  isMania: widget.isMania,
                                  fullAnimations: widget.fullAnimations,
                                  statusLabel: '',
                                  showProgressBar: false,
                                  showStatusLabel: false,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Бесшовная светящаяся полоса прогресса по нижнему краю сцены
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 4,
                  color: Colors.white.withValues(alpha: 0.08),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: widget.revealed ? 1.0 : clamped,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: widget.revealed
                            ? LinearGradient(
                                colors: [
                                  widget.lastAnswerCorrect ? t.success : t.danger,
                                  widget.lastAnswerCorrect ? t.accentPrimary : t.danger,
                                ],
                              )
                            : t.accentGradient,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topDeckHeader(AppThemeTokens t) {
    final dotColor = widget.revealed
        ? (widget.lastAnswerCorrect ? t.success : t.danger)
        : (widget.isPlaying ? t.accentPrimary : t.warning);

    return Row(
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) => Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor.withValues(
                alpha: widget.isPlaying ? (0.45 + _pulse.value * 0.55) : 0.9,
              ),
              boxShadow: widget.isPlaying
                  ? [BoxShadow(color: dotColor.withValues(alpha: 0.65), blurRadius: 8)]
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            widget.statusLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textPrimary.withValues(alpha: 0.88),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
        if (widget.modePill.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: (widget.isMania ? t.accentPrimary : Colors.white)
                  .withValues(alpha: widget.isMania ? 0.20 : 0.07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: widget.isMania
                    ? t.accentPrimary.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.12),
                width: 1.0,
              ),
            ),
            child: Text(
              widget.modePill,
              style: TextStyle(
                color: widget.isMania ? t.accentPrimary : t.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
        if (widget.timeBadge.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(
            widget.timeBadge,
            style: TextStyle(
              color: t.accentPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}
