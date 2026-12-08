import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../data/models/track_model.dart';

enum AnswerVisualState { idle, correct, wrong, dimmed }

class AnswerButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final letter = String.fromCharCode(65 + index);
    final artistOnly = answerStyle == AnswerStyle.artistOnly;

    final bgColor = switch (state) {
      AnswerVisualState.correct => t.success.withValues(alpha: 0.22),
      AnswerVisualState.wrong => t.danger.withValues(alpha: 0.22),
      AnswerVisualState.dimmed => t.surface.withValues(alpha: 0.45),
      AnswerVisualState.idle => t.surface,
    };

    final borderColor = switch (state) {
      AnswerVisualState.correct => t.success,
      AnswerVisualState.wrong => t.danger,
      AnswerVisualState.dimmed => t.cardBorder.withValues(alpha: 0.35),
      AnswerVisualState.idle => t.cardBorder,
    };

    final trailingIcon = switch (state) {
      AnswerVisualState.correct => Icon(Icons.check_circle_rounded, color: t.success),
      AnswerVisualState.wrong => Icon(Icons.cancel_rounded, color: t.danger),
      _ => null,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(t.buttonRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: largeFont ? 11 : 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(t.buttonRadius),
          border: Border.all(
            color: borderColor,
            width: state == AnswerVisualState.idle ? 1.0 : 1.7,
          ),
        ),
        child: Row(
          children: [
            _LeadingArtwork(
              letter: letter,
              coverUrl: showCover && !artistOnly ? track.coverUrl : null,
              borderColor: borderColor,
              dimmed: state == AnswerVisualState.dimmed,
              tokens: t,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    artistOnly ? track.artist : track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: state == AnswerVisualState.dimmed
                          ? t.textSecondary
                          : t.textPrimary,
                      fontSize: largeFont ? 16 : 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!artistOnly) ...[
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: largeFont ? 13.5 : 12,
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
                cacheWidth: 96,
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
                color: Colors.black.withValues(alpha: 0.72),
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
