import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class PlaylistSkeletonGrid extends StatefulWidget {
  const PlaylistSkeletonGrid({
    super.key,
    required this.columns,
    this.aspectRatio = 1.04,
  });

  final int columns;
  final double aspectRatio;

  @override
  State<PlaylistSkeletonGrid> createState() => _PlaylistSkeletonGridState();
}

class _PlaylistSkeletonGridState extends State<PlaylistSkeletonGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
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
    final darkFill = Color.alphaBlend(t.surface, t.bgSecondary);

    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) {
        final alpha = 0.05 + _pulse.value * 0.06;
        final blockColor = Colors.white.withValues(alpha: alpha);

        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: widget.aspectRatio,
          ),
          itemCount: widget.columns * 3,
          itemBuilder: (_, __) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: darkFill,
              borderRadius: BorderRadius.circular(t.cardRadius),
              border: Border.all(color: t.cardBorder, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Container(
                  height: 13,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: blockColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 96,
                  decoration: BoxDecoration(
                    color: blockColor,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
