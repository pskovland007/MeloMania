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
    this.compact = false,
  });

  final int index;
  final TrackModel track;
  final AnswerVisualState state;
  final bool largeFont;
  final bool showCover;
  final AnswerStyle answerStyle;
  final VoidCallback? onTap;
  final bool compact;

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
    final isWide = MediaQuery.sizeOf(context).width >= 640 && !widget.compact;
    final letter = String.fromCharCode(65 + widget.index);
    final artistOnly = widget.answerStyle == AnswerStyle.artistOnly;
    final hasCover = widget.showCover && !artistOnly;

    final deepDark = Color.lerp(t.bgPrimary, t.bgSecondary, 0.56)!;
    final hoverFill = Color.alphaBlend(t.accentPrimary.withValues(alpha: 0.11), deepDark);

    final bgColor = switch (widget.state) {
      AnswerVisualState.correct =>
        Color.alphaBlend(t.success.withValues(alpha: 0.22), deepDark),
      AnswerVisualState.wrong =>
        Color.alphaBlend(t.danger.withValues(alpha: 0.22), deepDark),
      AnswerVisualState.dimmed => deepDark.withValues(alpha: 0.52),
      AnswerVisualState.idle => _hovered ? hoverFill : deepDark,
    };

    final borderColor = switch (widget.state) {
      AnswerVisualState.correct => t.success,
      AnswerVisualState.wrong => t.danger,
      AnswerVisualState.dimmed => Colors.white.withValues(alpha: 0.06),
      AnswerVisualState.idle => _hovered
          ? t.accentPrimary.withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.12),
    };

    final keyBadgeBg = switch (widget.state) {
      AnswerVisualState.correct => t.success,
      AnswerVisualState.wrong => t.danger,
      AnswerVisualState.dimmed => Colors.white.withValues(alpha: 0.06),
      AnswerVisualState.idle => _hovered
          ? t.accentPrimary
          : Colors.white.withValues(alpha: 0.08),
    };

    final keyBadgeText = switch (widget.state) {
      AnswerVisualState.correct => Colors.black,
      AnswerVisualState.wrong => Colors.white,
      AnswerVisualState.dimmed => t.textSecondary.withValues(alpha: 0.55),
      AnswerVisualState.idle => _hovered ? Colors.black : t.textPrimary.withValues(alpha: 0.9),
    };

    final trailingIcon = switch (widget.state) {
      AnswerVisualState.correct => Icon(Icons.check_circle_rounded, color: t.success, size: 22),
      AnswerVisualState.wrong => Icon(Icons.cancel_rounded, color: t.danger, size: 22),
      _ => null,
    };

    final artSize = widget.compact ? 42.0 : (isWide ? 66.0 : 56.0);
    final titleSize = widget.compact
        ? (widget.largeFont ? 15.0 : 13.5)
        : (isWide
            ? (widget.largeFont ? 18.0 : 16.0)
            : (widget.largeFont ? 17.0 : 15.0));
    final artistSize = widget.compact
        ? (widget.largeFont ? 12.5 : 11.5)
        : (isWide
            ? (widget.largeFont ? 14.5 : 13.5)
            : (widget.largeFont ? 14.0 : 13.0));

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
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 10 : (isWide ? 14 : 12),
              vertical: widget.compact ? 7 : 10,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(t.buttonRadius),
              border: Border.all(
                color: borderColor,
                width: widget.state == AnswerVisualState.idle
                    ? (_hovered ? 1.3 : 1.0)
                    : 1.6,
              ),
              boxShadow: [
                if (widget.state != AnswerVisualState.dimmed)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: _hovered ? 0.34 : 0.22),
                    blurRadius: _hovered ? 14 : 8,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Row(
              children: [
                // Отдельная клавиша-индикатор A/B/C/D (не перекрывает обложку!)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: widget.compact ? 26 : 30,
                  height: widget.compact ? 26 : 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: keyBadgeBg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: widget.state == AnswerVisualState.idle && !_hovered
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.transparent,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: keyBadgeText,
                      fontSize: widget.compact ? 12 : 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                SizedBox(width: widget.compact ? 9 : 12),
                if (hasCover) ...[
                  _CleanArtwork(
                    coverUrl: widget.track.coverUrl,
                    size: artSize,
                    dimmed: widget.state == AnswerVisualState.dimmed,
                    tokens: t,
                  ),
                  SizedBox(width: widget.compact ? 10 : 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        artistOnly ? widget.track.artist : widget.track.title,
                        maxLines: widget.compact ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.state == AnswerVisualState.dimmed
                              ? t.textSecondary.withValues(alpha: 0.7)
                              : t.textPrimary,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                        ),
                      ),
                      if (!artistOnly) ...[
                        SizedBox(height: widget.compact ? 2 : 4),
                        Text(
                          widget.track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.state == AnswerVisualState.dimmed
                                ? t.textSecondary.withValues(alpha: 0.55)
                                : t.textSecondary,
                            fontSize: artistSize,
                            fontWeight: FontWeight.w600,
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
          final s = 1.0 + sin(_fxCtrl.value * pi) * 0.024;
          return Transform.scale(scale: s, child: child);
        }
        return child!;
      },
      child: card,
    );
  }
}

class _CleanArtwork extends StatelessWidget {
  const _CleanArtwork({
    required this.coverUrl,
    required this.size,
    required this.dimmed,
    required this.tokens,
  });

  final String? coverUrl;
  final double size;
  final bool dimmed;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(11);
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: tokens.accentGradient,
        borderRadius: radius,
      ),
      child: Icon(Icons.music_note_rounded, color: Colors.white, size: size * 0.44),
    );

    if (coverUrl == null || coverUrl!.isEmpty) {
      return Opacity(opacity: dimmed ? 0.45 : 1.0, child: placeholder);
    }

    return ClipRRect(
      borderRadius: radius,
      child: Opacity(
        opacity: dimmed ? 0.42 : 1.0,
        child: Image.network(
          coverUrl!,
          width: size,
          height: size,
          cacheWidth: 200,
          filterQuality: FilterQuality.high,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder,
        ),
      ),
    );
  }
}
