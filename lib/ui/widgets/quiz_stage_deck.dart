import 'dart:ui';
import 'package:flutter/foundation.dart';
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
    required this.progressListenable,
    required this.isMania,
    required this.fullAnimations,
    required this.statusLabel,
    required this.modePill,
    required this.track,
    required this.lastAnswerCorrect,
    required this.breakdown,
    this.blitzElapsedListenable,
    this.totalClipMs = 3000,
    this.isBlitz = false,
    this.isChorusStart = false,
  });

  final bool isPlaying;
  final bool revealed;
  final ValueListenable<double> progressListenable;
  final ValueListenable<int>? blitzElapsedListenable;
  final int totalClipMs;
  final bool isBlitz;
  final bool isMania;
  final bool fullAnimations;
  final String statusLabel;
  final String modePill;
  final TrackModel track;
  final bool lastAnswerCorrect;
  final ScoreBreakdown? breakdown;
  final bool isChorusStart;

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
      duration: const Duration(milliseconds: 1400),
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
    final deepTop = Color.lerp(t.bgPrimary, t.bgSecondary, 0.35)!;
    final deepBottom = Color.lerp(t.bgPrimary, t.bgSecondary, 0.72)!;
    final radius = BorderRadius.circular(t.cardRadius + 2);

    final borderColor = widget.revealed
        ? (widget.lastAnswerCorrect ? t.success : t.danger).withValues(alpha: 0.75)
        : (widget.isMania
            ? t.accentPrimary.withValues(alpha: 0.85)
            : (widget.isPlaying
                ? t.accentPrimary.withValues(alpha: 0.38)
                : Colors.white.withValues(alpha: 0.12)));

    return SizedBox(
      height: 196,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [deepTop, deepBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: radius,
          border: Border.all(
            color: borderColor,
            width: widget.isMania || widget.revealed ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
            if (widget.isPlaying || widget.isMania)
              BoxShadow(
                color: t.accentPrimary.withValues(alpha: widget.isMania ? 0.22 : 0.10),
                blurRadius: widget.isMania ? 26 : 18,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(t.cardRadius + 1),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) {
                    final glowAlpha = widget.isPlaying
                        ? (widget.isMania ? 0.22 : 0.13) + _pulse.value * 0.06
                        : 0.05;
                    return IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, 0.15),
                            radius: 0.92,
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
              ),

              if (widget.revealed &&
                  widget.track.coverUrl != null &&
                  widget.track.coverUrl!.isNotEmpty)
                IgnorePointer(
                  child: Opacity(
                    opacity: 0.20,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Image.network(
                        widget.track.coverUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: 160,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  children: [
                    _topDeckHeader(t),
                    const SizedBox(height: 4),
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
                                  progress: widget.progressListenable.value,
                                  progressListenable: widget.progressListenable,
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

              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 3.5,
                  color: Colors.white.withValues(alpha: 0.08),
                  alignment: Alignment.centerLeft,
                  child: widget.revealed
                      ? FractionallySizedBox(
                          widthFactor: 1.0,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  widget.lastAnswerCorrect ? t.success : t.danger,
                                  widget.lastAnswerCorrect ? t.accentPrimary : t.danger,
                                ],
                              ),
                            ),
                          ),
                        )
                      : ValueListenableBuilder<double>(
                          valueListenable: widget.progressListenable,
                          builder: (_, progress, __) => FractionallySizedBox(
                            widthFactor: progress.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(gradient: t.accentGradient),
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
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor.withValues(
                  alpha: widget.isPlaying ? (0.5 + _pulse.value * 0.5) : 0.9,
                ),
                boxShadow: widget.isPlaying
                    ? [BoxShadow(color: dotColor.withValues(alpha: 0.65), blurRadius: 8)]
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            widget.statusLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.textPrimary.withValues(alpha: 0.90),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (widget.isChorusStart) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: t.warning.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: t.warning.withValues(alpha: 0.45), width: 1.0),
            ),
            child: Text(
              'ПРИПЕВ',
              style: TextStyle(
                color: t.warning,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (widget.modePill.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: (widget.isMania ? t.accentPrimary : Colors.white)
                  .withValues(alpha: widget.isMania ? 0.22 : 0.06),
              borderRadius: BorderRadius.circular(7),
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
        if (!widget.revealed) ...[
          const SizedBox(width: 8),
          _buildTimeBadge(t),
        ],
      ],
    );
  }

  Widget _buildTimeBadge(AppThemeTokens t) {
    final style = TextStyle(
      color: t.accentPrimary,
      fontSize: 12,
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (widget.isBlitz && widget.blitzElapsedListenable != null) {
      return ValueListenableBuilder<int>(
        valueListenable: widget.blitzElapsedListenable!,
        builder: (_, ms, __) {
          final sec = (ms / 1000.0).toStringAsFixed(1);
          return Text('${sec}с', style: style);
        },
      );
    }

    return ValueListenableBuilder<double>(
      valueListenable: widget.progressListenable,
      builder: (_, progress, __) {
        final totalMs = widget.totalClipMs;
        final currentSec = ((totalMs * progress.clamp(0.0, 1.0)) / 1000.0).toStringAsFixed(1);
        final totalSec = (totalMs / 1000.0).toStringAsFixed(1);
        return Text('$currentSec / ${totalSec}с', style: style);
      },
    );
  }
}
