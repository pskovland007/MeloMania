import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/track_model.dart';
import '../../game/engine/session_history.dart';

class MistakesStore extends ChangeNotifier {
  MistakesStore._();
  static final MistakesStore instance = MistakesStore._();

  static const _storageKey = 'mistake_tracks_v1';
  static const int maxStored = 80;

  SharedPreferences? _prefs;
  bool _initialized = false;
  final List<TrackModel> _tracks = [];

  List<TrackModel> get tracks => List.unmodifiable(_tracks);
  int get count => _tracks.length;
  bool get hasMistakes => _tracks.isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _tracks
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(TrackModel.fromJson)
                .where((t) => t.id.isNotEmpty && t.title.isNotEmpty),
          );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> addMistake(TrackModel track) async {
    await init();
    final fp = SessionHistory.fingerprintOf(track);
    final exists = _tracks.any(
      (e) => e.uniqueKey == track.uniqueKey || SessionHistory.fingerprintOf(e) == fp,
    );
    if (exists) return;
    _tracks.insert(0, track);
    if (_tracks.length > maxStored) {
      _tracks.removeRange(maxStored, _tracks.length);
    }
    await _save();
    notifyListeners();
  }

  Future<bool> removeResolved(TrackModel track) async {
    await init();
    final fp = SessionHistory.fingerprintOf(track);
    final before = _tracks.length;
    _tracks.removeWhere(
      (e) => e.uniqueKey == track.uniqueKey || SessionHistory.fingerprintOf(e) == fp,
    );
    if (_tracks.length != before) {
      await _save();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> clear() async {
    await init();
    _tracks.clear();
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    final encoded = jsonEncode(_tracks.map((e) => e.toJson()).toList());
    await _prefs?.setString(_storageKey, encoded);
  }
}
