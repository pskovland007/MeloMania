import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/track_model.dart';

enum AnswerVisualState { idle, correct, wrong, dimmed }

class AnswerButton extends StatelessWidget {
  const AnswerButton({
    super.key,
    required this.index,
    required this.track,
    required this.state,
    required this.largeFont,
    required this.onTap,
  });

  final int index;
  final TrackModel track;
  final AnswerVisualState state;
  final bool largeFont;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final labelLetter = String.fromCharCode(65 + index);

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
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: largeFont ? 14 : 11,
        ),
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
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: borderColor.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                labelLetter,
                style: TextStyle(
                  color: state == AnswerVisualState.dimmed ? t.textSecondary : t.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    track.title,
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
                  const SizedBox(height: 2),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textSecondary,
                      fontSize: largeFont ? 14 : 12,
                    ),
                  ),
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
