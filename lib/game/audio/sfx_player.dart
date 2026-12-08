import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';

enum SfxType {
  correct('assets/sfx/correct.wav'),
  wrong('assets/sfx/wrong.wav'),
  combo('assets/sfx/combo.wav'),
  buzzer('assets/sfx/buzzer.wav'),
  tick('assets/sfx/tick.wav');

  const SfxType(this.assetPath);
  final String assetPath;
}

class SfxPlayer {
  SfxPlayer(this._settings) : _player = Player();

  final SettingsStore _settings;
  final Player _player;
  bool _disposed = false;

  Future<void> play(SfxType type) async {
    if (_disposed) return;
    final volume = _settings.sfxVolume;
    if (volume <= 0.01) return;

    try {
      final scale = type == SfxType.tick ? 0.65 : 1.0;
      await _player.setVolume((volume * 100.0 * scale).clamp(0.0, 100.0));
      await _player.open(Media('asset:///${type.assetPath}'), play: true);
    } catch (e) {
      AppLogger.instance.debug('SFX', 'Fallback системного звука для ${type.name}: $e');
      if (type != SfxType.tick) {
        try {
          await SystemSound.play(SystemSoundType.click);
        } catch (_) {}
      }
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _player.dispose();
  }
}
