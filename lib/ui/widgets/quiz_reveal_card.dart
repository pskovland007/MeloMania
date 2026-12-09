import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/theme/app_theme_type.dart';
import '../../data/models/track_model.dart';
import '../../game/engine/score_calculator.dart';

class QuizRevealCard extends StatefulWidget {
  const QuizRevealCard({
    super.key,
    required this.track,
    required this.isCorrect,
    required this.breakdown,
  });

  final TrackModel track;
  final bool isCorrect;
  final ScoreBreakdown? breakdown;

  @override
  State<QuizRevealCard> createState() => _QuizRevealCardState();
}

class _QuizRevealCardState extends State<QuizRevealCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final statusColor = widget.isCorrect ? t.success : t.danger;
    final pts = widget.breakdown?.totalPoints ?? 0;
    final isVinyl = t.themeType == AppThemeType.vinyl;

    return Row(
      children: [
        isVinyl ? _vinylArt(t) : _squareArt(t),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    widget.isCorrect ? Icons.check_circle_rounded : Icons.close_rounded,
                    color: statusColor,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.isCorrect ? 'Верно! +$pts очков' : 'Не угадал',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (widget.breakdown != null && widget.breakdown!.maniaMultiplier > 1) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: t.accentGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '×2',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                widget.track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 13),
                    ),
                  ),
                  if (widget.track.hasValidYear) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: t.accentPrimary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${widget.track.releaseYear} г.',
                        style: TextStyle(
                          color: t.accentPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _squareArt(AppThemeTokens t) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: widget.track.coverUrl != null
            ? Image.network(
                widget.track.coverUrl!,
                width: 100,
                height: 100,
                cacheWidth: 320,
                filterQuality: FilterQuality.high,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackCover(t, 100),
              )
            : _fallbackCover(t, 100),
      );

  Widget _vinylArt(AppThemeTokens t) => AnimatedBuilder(
        animation: _spin,
        builder: (_, child) => Transform.rotate(angle: _spin.value * 2 * pi, child: child),
        child: Container(
          width: 106,
          height: 106,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF151312),
            border: Border.all(color: t.accentPrimary.withValues(alpha: 0.45), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 10)],
          ),
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              ClipOval(
                child: widget.track.coverUrl != null
                    ? Image.network(
                        widget.track.coverUrl!,
                        width: 56,
                        height: 56,
                        cacheWidth: 220,
                        filterQuality: FilterQuality.high,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _fallbackCover(t, 56),
                      )
                    : _fallbackCover(t, 56),
              ),
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.bgPrimary,
                  border: Border.all(color: t.accentPrimary.withValues(alpha: 0.7), width: 1.5),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _fallbackCover(AppThemeTokens t, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: t.accentGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(Icons.album_rounded, color: Colors.white, size: size * 0.42),
      );
}
