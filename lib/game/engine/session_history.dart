import 'package:flutter/foundation.dart';
import '../../core/logger/app_logger.dart';
import '../../data/models/track_model.dart';

class SessionHistory extends ChangeNotifier {
  SessionHistory._();

  static final SessionHistory instance = SessionHistory._();

  final Set<String> _fingerprints = {};
  final Set<String> _uniqueKeys = {};

  int get count => _fingerprints.length;

  bool hasPlayed(TrackModel track) {
    if (_uniqueKeys.contains(track.uniqueKey)) return true;
    return _fingerprints.contains(fingerprintOf(track));
  }

  void markPlayed(TrackModel track) {
    _uniqueKeys.add(track.uniqueKey);
    final fp = fingerprintOf(track);
    if (_fingerprints.add(fp)) {
      notifyListeners();
    }
  }

  void clear() {
    _fingerprints.clear();
    _uniqueKeys.clear();
    AppLogger.instance.info('SESSION', 'История сыгранных треков сессии очищена');
    notifyListeners();
  }

  static String fingerprintOf(TrackModel track) {
    final artist = _clean(track.artist.split(',').first);
    final title = _clean(track.title);
    return '$artist|$title';
  }

  static String _clean(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
        .replaceAll(RegExp(r'feat\.?|ft\.?'), ' ')
        .replaceAll(RegExp(r'[^a-zа-яё0-9]+'), ' ')
        .trim();
  }
}
