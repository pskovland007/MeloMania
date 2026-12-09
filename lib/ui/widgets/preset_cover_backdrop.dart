import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';

class PresetCoverBackdrop extends StatelessWidget {
  const PresetCoverBackdrop({
    super.key,
    required this.playlist,
    this.compact = false,
  });

  final PlaylistModel playlist;
  final bool compact;

  List<Color> _paletteFor() {
    final title = playlist.title.toLowerCase();
    if (playlist.kind == PlaylistKind.chart) {
      return const [Color(0xFF431407), Color(0xFFEA580C), Color(0xFFF59E0B)];
    }
    if (playlist.kind == PlaylistKind.wave) {
      return const [Color(0xFF1E1B4B), Color(0xFF6D28D9), Color(0xFFEC4899)];
    }
    if (title.contains('90')) {
      return const [Color(0xFF3B0764), Color(0xFF9333EA), Color(0xFF06B6D4)];
    }
    if (title.contains('2000') || title.contains('00')) {
      return const [Color(0xFF172554), Color(0xFF2563EB), Color(0xFF38BDF8)];
    }
    if (title.contains('80') || title.contains('диско')) {
      return const [Color(0xFF4A044E), Color(0xFFDB2777), Color(0xFFF59E0B)];
    }
    if (title.contains('рок') || title.contains('rock')) {
      return const [Color(0xFF271216), Color(0xFF991B1B), Color(0xFFF97316)];
    }
    if (title.contains('рэп') || title.contains('hip') || title.contains('хип')) {
      return const [Color(0xFF111827), Color(0xFF374151), Color(0xFFF59E0B)];
    }
    if (title.contains('саундтрек') || title.contains('фильм')) {
      return const [Color(0xFF042F2E), Color(0xFF0F766E), Color(0xFF2DD4BF)];
    }
    if (playlist.source == MusicSource.qobuz) {
      return const [Color(0xFF0C2340), Color(0xFF1D4ED8), Color(0xFF38BDF8)];
    }
    final hash = playlist.title.codeUnits.fold<int>(0, (a, b) => a + b * 17);
    const presets = [
      [Color(0xFF2E1065), Color(0xFF7C3AED), Color(0xFFF472B6)],
      [Color(0xFF0F2942), Color(0xFF0284C7), Color(0xFF38BDF8)],
      [Color(0xFF3F1D10), Color(0xFFD97706), Color(0xFFFBBF24)],
      [Color(0xFF064E3B), Color(0xFF059669), Color(0xFF34D399)],
    ];
    return presets[hash % presets.length];
  }

  IconData _iconFor() => switch (playlist.kind) {
        PlaylistKind.chart => Icons.trending_up_rounded,
        PlaylistKind.wave => Icons.graphic_eq_rounded,
        PlaylistKind.editorial => Icons.auto_awesome_rounded,
        PlaylistKind.user => Icons.favorite_rounded,
        PlaylistKind.artist => Icons.person_rounded,
        PlaylistKind.search => Icons.album_rounded,
        PlaylistKind.preset => Icons.headphones_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final colors = _paletteFor();
    final seed = playlist.title.hashCode;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors[0], colors[1]],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _EditorialArtPainter(
              accent: colors[2],
              seed: seed,
              compact: compact,
            ),
          ),
          if (!compact)
            Align(
              alignment: const Alignment(0, -0.22),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 1.0,
                  ),
                ),
                child: Icon(_iconFor(), color: Colors.white.withValues(alpha: 0.92), size: 28),
              ),
            )
          else
            Center(
              child: Icon(_iconFor(), color: Colors.white.withValues(alpha: 0.92), size: 22),
            ),
        ],
      ),
    );
  }
}

class _EditorialArtPainter extends CustomPainter {
  _EditorialArtPainter({
    required this.accent,
    required this.seed,
    required this.compact,
  });

  final Color accent;
  final int seed;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final glow1 = Paint()
      ..shader = RadialGradient(
        colors: [accent.withValues(alpha: 0.42), accent.withValues(alpha: 0.0)],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.85, size.height * 0.18),
          radius: size.shortestSide * 0.85,
        ),
      );
    canvas.drawRect(Offset.zero & size, glow1);

    if (compact) return;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.09);

    final center = Offset(size.width * 0.5, size.height * 0.40);
    for (var r = 38.0; r <= size.shortestSide * 0.72; r += 16.0) {
      canvas.drawCircle(center, r, ringPaint);
    }

    final barPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final rnd = Random(seed);
    const bars = 12;
    final step = size.width / (bars + 1);
    for (var i = 1; i <= bars; i++) {
      final h = size.height * (0.08 + rnd.nextDouble() * 0.22);
      final x = step * i;
      final y = size.height * 0.56;
      canvas.drawLine(Offset(x, y - h * 0.5), Offset(x, y + h * 0.5), barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialArtPainter old) =>
      old.accent != accent || old.seed != seed || old.compact != compact;
}
