import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../data/models/track_model.dart';

enum AnswerVisualState { idle, correct, wrong, dimmed }

class AnswerButton extends StatefulWidget {
  const AnswerButton({
    super.key,
    required this.index,
    required this.track,
    required this.state,
    required this.largeFont,
    required this.showCover,
    required this.answerStyle,
    required this.onTap,
  });

  final int index;
  final TrackModel track;
  final AnswerVisualState state;
  final bool largeFont;
  final bool showCover;
  final AnswerStyle answerStyle;
  final VoidCallback? onTap;

  @override
  State<AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<AnswerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fxCtrl;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _fxCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant AnswerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state &&
        (widget.state == AnswerVisualState.wrong ||
            widget.state == AnswerVisualState.correct)) {
      _fxCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final letter = String.fromCharCode(65 + widget.index);
    final artistOnly = widget.answerStyle == AnswerStyle.artistOnly;
    final darkBase = Color.alphaBlend(t.surface, t.bgSecondary);

    final bgColor = switch (widget.state) {
      AnswerVisualState.correct =>
        Color.alphaBlend(t.success.withValues(alpha: 0.22), t.bgSecondary),
      AnswerVisualState.wrong =>
        Color.alphaBlend(t.danger.withValues(alpha: 0.22), t.bgSecondary),
      AnswerVisualState.dimmed => darkBase.withValues(alpha: 0.55),
      AnswerVisualState.idle => _hovered
          ? Color.alphaBlend(Colors.white.withValues(alpha: 0.06), darkBase)
          : darkBase,
    };

    final borderColor = switch (widget.state) {
      AnswerVisualState.correct => t.success,
      AnswerVisualState.wrong => t.danger,
      AnswerVisualState.dimmed => t.cardBorder.withValues(alpha: 0.4),
      AnswerVisualState.idle =>
        _hovered ? t.accentPrimary.withValues(alpha: 0.65) : t.cardBorder,
    };

    final trailingIcon = switch (widget.state) {
      AnswerVisualState.correct => Icon(Icons.check_circle_rounded, color: t.success),
      AnswerVisualState.wrong => Icon(Icons.cancel_rounded, color: t.danger),
      _ => null,
    };

    final card = MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(t.buttonRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: widget.largeFont ? 11 : 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(t.buttonRadius),
              border: Border.all(
                color: borderColor,
                width: widget.state == AnswerVisualState.idle ? 1.0 : 1.5,
              ),
            ),
            child: Row(
              children: [
                _LeadingArtwork(
                  letter: letter,
                  coverUrl: widget.showCover && !artistOnly ? widget.track.coverUrl : null,
                  borderColor: borderColor,
                  dimmed: widget.state == AnswerVisualState.dimmed,
                  tokens: t,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        artistOnly ? widget.track.artist : widget.track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.state == AnswerVisualState.dimmed
                              ? t.textSecondary
                              : t.textPrimary,
                          fontSize: widget.largeFont ? 16 : 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!artistOnly) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.textSecondary,
                            fontSize: widget.largeFont ? 13.5 : 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  trailingIcon,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _fxCtrl,
      builder: (_, child) {
        if (widget.state == AnswerVisualState.wrong && _fxCtrl.isAnimating) {
          final dx = sin(_fxCtrl.value * pi * 5) * (1.0 - _fxCtrl.value) * 9.0;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        }
        if (widget.state == AnswerVisualState.correct && _fxCtrl.isAnimating) {
          final s = 1.0 + sin(_fxCtrl.value * pi) * 0.025;
          return Transform.scale(scale: s, child: child);
        }
        return child!;
      },
      child: card,
    );
  }
}

class _LeadingArtwork extends StatelessWidget {
  const _LeadingArtwork({
    required this.letter,
    required this.coverUrl,
    required this.borderColor,
    required this.dimmed,
    required this.tokens,
  });

  final String letter;
  final String? coverUrl;
  final Color borderColor;
  final bool dimmed;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    if (coverUrl == null || coverUrl!.isEmpty) {
      return Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: borderColor.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          letter,
          style: TextStyle(
            color: dimmed ? tokens.textSecondary : tokens.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      );
    }

    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Opacity(
              opacity: dimmed ? 0.45 : 1.0,
              child: Image.network(
                coverUrl!,
                cacheWidth: 160,
                filterQuality: FilterQuality.high,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(gradient: tokens.accentGradient),
                  child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
          Positioned(
            left: 3,
            top: 3,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.74),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                letter,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
