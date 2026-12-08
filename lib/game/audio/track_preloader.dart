import '../../core/logger/app_logger.dart';
import '../../data/models/track_model.dart';
import '../../data/providers/provider_registry.dart';

class _CachedStream {
  const _CachedStream(this.url, this.fetchedAt);
  final String url;
  final DateTime fetchedAt;
}

class TrackPreloader {
  TrackPreloader(this._registry);

  static const Duration _cacheTtl = Duration(minutes: 8);

  final ProviderRegistry _registry;
  final Map<String, _CachedStream> _cache = {};
  final Map<String, Future<String?>> _inFlight = {};

  void preload(TrackModel track) {
    final key = track.uniqueKey;
    if (_getValidCached(key) != null || _inFlight.containsKey(key)) return;

    AppLogger.instance.debug('PRELOADER', 'Предзагрузка: ${track.artist} — ${track.title}');
    final future = _resolveAndCache(track);
    _inFlight[key] = future;
    future.whenComplete(() => _inFlight.remove(key));
  }

  Future<String?> getOrResolve(TrackModel track) async {
    final key = track.uniqueKey;
    final cached = _getValidCached(key);
    if (cached != null) return cached;

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _resolveAndCache(track);
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  void invalidate(TrackModel track) {
    _cache.remove(track.uniqueKey);
  }

  void clear() {
    _cache.clear();
    _inFlight.clear();
  }

  String? _getValidCached(String key) {
    final entry = _cache[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.fetchedAt) > _cacheTtl) {
      _cache.remove(key);
      return null;
    }
    return entry.url;
  }

  Future<String?> _resolveAndCache(TrackModel track) async {
    try {
      final url = await _registry.resolveStreamUrl(track);
      if (url != null && url.isNotEmpty) {
        _cache[track.uniqueKey] = _CachedStream(url, DateTime.now());
        if (_cache.length > 16) {
          _cache.remove(_cache.keys.first);
        }
        return url;
      }
      return null;
    } catch (e) {
      AppLogger.instance.warn('PRELOADER', 'Сбой предзагрузки "${track.title}": $e');
      return null;
    }
  }
}
