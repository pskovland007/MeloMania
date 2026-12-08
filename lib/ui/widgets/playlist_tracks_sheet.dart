import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';
import '../../data/providers/provider_registry.dart';

class PlaylistTracksSheet extends StatefulWidget {
  const PlaylistTracksSheet({
    super.key,
    required this.playlist,
    required this.registry,
  });

  final PlaylistModel playlist;
  final ProviderRegistry registry;

  static Future<void> show(
    BuildContext context, {
    required PlaylistModel playlist,
    required ProviderRegistry registry,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PlaylistTracksSheet(playlist: playlist, registry: registry),
      );

  @override
  State<PlaylistTracksSheet> createState() => _PlaylistTracksSheetState();
}

class _PlaylistTracksSheetState extends State<PlaylistTracksSheet> {
  List<TrackModel> _tracks = const [];
  bool _loading = true;
  String? _testingTrackId;
  String? _streamStatus;
  bool _streamOk = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await widget.registry.loadTracks(widget.playlist, limit: 30);
    if (!mounted) return;
    setState(() {
      _tracks = items;
      _loading = false;
    });
  }

  Future<void> _testStream(TrackModel track) async {
    setState(() {
      _testingTrackId = track.id;
      _streamStatus = null;
    });
    final url = await widget.registry.resolveStreamUrl(track);
    if (!mounted) return;
    setState(() {
      _testingTrackId = null;
      _streamOk = url != null && url.isNotEmpty;
      _streamStatus = _streamOk
          ? 'Поток получен: ${track.artist} — ${track.title}'
          : 'Не удалось получить ссылку для "${track.title}" (см. журнал)';
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.78,
      decoration: BoxDecoration(
        color: t.bgSecondary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: t.cardBorder)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: t.cardBorder,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.playlist.title,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${widget.playlist.source.displayName} • загружено: ${_tracks.length}',
                        style: TextStyle(color: t.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          if (_streamStatus != null) _statusBanner(t),
          Expanded(child: _buildList(t)),
        ],
      ),
    );
  }

  Widget _statusBanner(AppThemeTokens t) {
    final color = _streamOk ? t.success : t.danger;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(_streamStatus!,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildList(AppThemeTokens t) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_tracks.isEmpty) {
      return Center(
        child: Text(
          'Треки не найдены. Подробности записаны в журнал логов.',
          style: TextStyle(color: t.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: _tracks.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, idx) => _trackTile(_tracks[idx], t),
    );
  }

  Widget _trackTile(TrackModel track, AppThemeTokens t) {
    final placeholder = Container(
      width: 44,
      height: 44,
      color: t.surface,
      child: Icon(Icons.music_note_rounded, color: t.accentPrimary, size: 20),
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: track.coverUrl != null
            ? Image.network(track.coverUrl!, width: 44, height: 44, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => placeholder)
            : placeholder,
      ),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text('${track.artist} • ${track.formattedDuration}',
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: t.textSecondary, fontSize: 12)),
      trailing: _testingTrackId == track.id
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : IconButton(
              tooltip: 'Проверить ссылку потока',
              onPressed: () => _testStream(track),
              icon: Icon(Icons.link_rounded, color: t.accentPrimary),
            ),
    );
  }
}
