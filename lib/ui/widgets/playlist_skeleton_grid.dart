import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';

class PlaylistSkeletonGrid extends StatefulWidget {
  const PlaylistSkeletonGrid({super.key, required this.columns});

  final int columns;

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
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) {
        final alpha = 0.06 + _pulse.value * 0.08;
        final blockColor = Colors.white.withValues(alpha: alpha);

        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.columns,
            crossAxisSpacing: 11,
            mainAxisSpacing: 11,
            childAspectRatio: 1.28,
          ),
          itemCount: widget.columns * 3,
          itemBuilder: (_, __) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(t.cardRadius),
              border: Border.all(color: t.cardBorder.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: blockColor,
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                const Spacer(),
                Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: blockColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 84,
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
