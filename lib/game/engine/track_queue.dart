import 'dart:math';
import '../../data/models/playlist_model.dart';
import '../../data/models/track_model.dart';
import '../../data/providers/provider_registry.dart';

class TrackQueue {
  TrackQueue({
    required this.playlist,
    required this.registry,
    Random? random,
  }) : _random = random ?? Random();

  final PlaylistModel playlist;
  final ProviderRegistry registry;
  final Random _random;

  final List<TrackModel> _pool = [];
  final List<TrackModel> _queue = [];

  List<TrackModel> get pool => List.unmodifiable(_pool);
  List<TrackModel> get upcoming => List.unmodifiable(_queue);

  Future<bool> loadInitial() async {
    final loaded = await registry.loadTracks(playlist, limit: 60);
    final valid = loaded.where((t) => t.title.isNotEmpty).toList();
    if (valid.length < 4) return false;
    _pool
      ..clear()
      ..addAll(valid);
    _refill();
    return true;
  }

  Future<TrackModel?> next() async {
    if (_queue.isEmpty) await _replenish();
    if (_queue.isEmpty) return null;
    return _queue.removeAt(0);
  }

  Future<void> _replenish() async {
    if (playlist.kind == PlaylistKind.wave) {
      final more = await registry.loadTracks(playlist, limit: 25);
      if (more.isNotEmpty) {
        for (final t in more) {
          if (!_pool.any((e) => e.uniqueKey == t.uniqueKey)) _pool.add(t);
        }
        _queue.addAll(more..shuffle(_random));
        return;
      }
    }
    _refill();
  }

  void _refill() {
    _queue
      ..clear()
      ..addAll(_pool)
      ..shuffle(_random);
  }
}
