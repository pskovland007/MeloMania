import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/playlist_model.dart';

class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();
  static final FavoritesStore instance = FavoritesStore._();

  static const _storageKey = 'favorite_playlists_v1';
  SharedPreferences? _prefs;
  bool _initialized = false;
  final List<PlaylistModel> _items = [];

  List<PlaylistModel> get items => List.unmodifiable(_items);
  int get count => _items.length;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(PlaylistModel.fromJson)
                .where((p) => p.title.isNotEmpty),
          );
      } catch (_) {}
    }
    notifyListeners();
  }

  bool isFavorite(PlaylistModel playlist) =>
      _items.any((e) => e.uniqueKey == playlist.uniqueKey);

  Future<void> toggle(PlaylistModel playlist) async {
    await init();
    final idx = _items.indexWhere((e) => e.uniqueKey == playlist.uniqueKey);
    if (idx >= 0) {
      _items.removeAt(idx);
    } else {
      _items.insert(0, playlist);
    }
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await _prefs?.setString(_storageKey, encoded);
  }
}
