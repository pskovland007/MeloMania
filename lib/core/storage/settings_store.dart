import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme_type.dart';

enum MusicSourceMode { yandex, qobuz, both }

enum AudioQualityMode { fastMp3, maximum }

class SettingsStore extends ChangeNotifier {
  SharedPreferences? _prefs;

  bool yandexEnabled = true;
  bool qobuzEnabled = false;
  String yandexToken = '';
  String qobuzToken = '';
  String qobuzAppId = '';
  String qobuzAppSecret = '';
  AudioQualityMode audioQuality = AudioQualityMode.fastMp3;

  AppThemeType themeType = AppThemeType.glass;
  bool fullEqualizerAnimations = true;
  bool largeAnswerFont = false;

  int tracksPerRound = 10; // 0 = бесконечно
  bool skipIntroSilence = true;
  bool showOptionCovers = true;
  int minPlaylistTracks = 20;
  double musicVolume = 0.85;
  double sfxVolume = 0.75;

  int duelAnswerSeconds = 6;
  bool duelErrorPenalty = true;
  bool duelFlipTopAndroid = true;
  String duelPlayer1Key = 'A';
  String duelPlayer2Key = 'L';

  bool autoCheckUpdates = true;
  bool verboseLogging = false;

  // Память последнего выбора для 4-шагового мастера и турбо-старта
  String lastAudience = 'solo'; // solo | duel | teams
  bool lastIsParty = false;
  String lastSoloFormat = 'classic';
  String lastClipMode = 'intro3s';
  bool lastStartFromChorus = false;
  String lastPartyMode = 'singleDevice';
  bool lastPartyBlitz = false;
  String lastEndCondition = 'byTracks';
  int lastTimeLimitSeconds = 180;
  String lastAnswerStyle = 'fourOptions';
  String lastPlayer1Name = 'Красная';
  String lastPlayer2Name = 'Синяя';

  MusicSourceMode get sourceMode {
    if (yandexEnabled && qobuzEnabled) return MusicSourceMode.both;
    if (qobuzEnabled && !yandexEnabled) return MusicSourceMode.qobuz;
    return MusicSourceMode.yandex;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    yandexToken = _prefs?.getString('yandex_token') ?? '';
    qobuzToken = _prefs?.getString('qobuz_token') ?? '';
    qobuzAppId = _prefs?.getString('qobuz_app_id') ?? '';
    qobuzAppSecret = _prefs?.getString('qobuz_app_secret') ?? '';

    final savedYa = _prefs?.getBool('yandex_enabled');
    final savedQo = _prefs?.getBool('qobuz_enabled');
    if (savedYa != null || savedQo != null) {
      yandexEnabled = savedYa ?? true;
      qobuzEnabled = savedQo ?? false;
    } else {
      final legacy = _prefs?.getString('source_mode') ?? 'yandex';
      yandexEnabled = legacy == 'yandex' || legacy == 'both';
      qobuzEnabled = legacy == 'qobuz' || legacy == 'both';
    }

    audioQuality = AudioQualityMode.values.firstWhere(
      (e) => e.name == _prefs?.getString('audio_quality'),
      orElse: () => AudioQualityMode.fastMp3,
    );

    themeType = AppThemeType.fromId(_prefs?.getString('theme_type'));
    fullEqualizerAnimations = _prefs?.getBool('full_eq_anim') ?? true;
    largeAnswerFont = _prefs?.getBool('large_answer_font') ?? false;

    tracksPerRound = _prefs?.getInt('tracks_per_round') ?? 10;
    skipIntroSilence = _prefs?.getBool('skip_intro_silence') ?? true;
    showOptionCovers = _prefs?.getBool('show_option_covers') ?? true;
    minPlaylistTracks = (_prefs?.getInt('min_playlist_tracks') ?? 20).clamp(10, 50);
    musicVolume = _prefs?.getDouble('music_volume') ?? 0.85;
    sfxVolume = _prefs?.getDouble('sfx_volume') ?? 0.75;

    duelAnswerSeconds = (_prefs?.getInt('duel_answer_sec') ?? 6).clamp(4, 10);
    duelErrorPenalty = _prefs?.getBool('duel_error_penalty') ?? true;
    duelFlipTopAndroid = _prefs?.getBool('duel_flip_top') ?? true;
    duelPlayer1Key = _prefs?.getString('duel_p1_key') ?? 'A';
    duelPlayer2Key = _prefs?.getString('duel_p2_key') ?? 'L';

    autoCheckUpdates = _prefs?.getBool('auto_check_updates') ?? true;
    verboseLogging = _prefs?.getBool('verbose_logging') ?? false;

    lastIsParty = _prefs?.getBool('last_is_party') ?? false;
    lastPartyMode = _prefs?.getString('last_party_mode') ?? 'singleDevice';
    lastAudience = _prefs?.getString('last_audience') ??
        (!lastIsParty
            ? 'solo'
            : (lastPartyMode == 'singleDevice' ? 'duel' : 'teams'));
    lastSoloFormat = _prefs?.getString('last_solo_format') ?? 'classic';
    lastClipMode = _prefs?.getString('last_clip_mode') ?? 'intro3s';
    lastStartFromChorus = _prefs?.getBool('last_start_from_chorus') ??
        (lastClipMode == 'chorus' || lastClipMode == 'flashChorus');
    lastPartyBlitz = _prefs?.getBool('last_party_blitz') ?? false;
    lastEndCondition = _prefs?.getString('last_end_condition') ?? 'byTracks';
    lastTimeLimitSeconds = (_prefs?.getInt('last_time_limit_sec') ?? 180).clamp(60, 600);
    lastAnswerStyle = _prefs?.getString('last_answer_style') ?? 'fourOptions';
    lastPlayer1Name = _prefs?.getString('last_p1_name') ?? 'Красная';
    lastPlayer2Name = _prefs?.getString('last_p2_name') ?? 'Синяя';
    notifyListeners();
  }

  Future<void> saveLastGameSetup({
    required String audience,
    required bool isParty,
    required String soloFormat,
    required String clipMode,
    required bool startFromChorus,
    required String partyMode,
    required bool partyBlitz,
    required String endCondition,
    required int trackLimit,
    required int timeLimitSeconds,
    required String answerStyle,
    required String player1Name,
    required String player2Name,
  }) async {
    lastAudience = audience;
    lastIsParty = isParty;
    lastSoloFormat = soloFormat;
    lastClipMode = clipMode;
    lastStartFromChorus = startFromChorus;
    lastPartyMode = partyMode;
    lastPartyBlitz = partyBlitz;
    lastEndCondition = endCondition;
    tracksPerRound = trackLimit;
    lastTimeLimitSeconds = timeLimitSeconds;
    lastAnswerStyle = answerStyle;
    lastPlayer1Name = player1Name.trim().isEmpty ? 'Красная' : player1Name.trim();
    lastPlayer2Name = player2Name.trim().isEmpty ? 'Синяя' : player2Name.trim();

    await _prefs?.setString('last_audience', lastAudience);
    await _prefs?.setBool('last_is_party', lastIsParty);
    await _prefs?.setString('last_solo_format', lastSoloFormat);
    await _prefs?.setString('last_clip_mode', lastClipMode);
    await _prefs?.setBool('last_start_from_chorus', lastStartFromChorus);
    await _prefs?.setString('last_party_mode', lastPartyMode);
    await _prefs?.setBool('last_party_blitz', lastPartyBlitz);
    await _prefs?.setString('last_end_condition', lastEndCondition);
    await _prefs?.setInt('tracks_per_round', tracksPerRound);
    await _prefs?.setInt('last_time_limit_sec', lastTimeLimitSeconds);
    await _prefs?.setString('last_answer_style', lastAnswerStyle);
    await _prefs?.setString('last_p1_name', lastPlayer1Name);
    await _prefs?.setString('last_p2_name', lastPlayer2Name);
    notifyListeners();
  }

  Future<void> setYandexEnabled(bool value) async {
    yandexEnabled = value;
    await _prefs?.setBool('yandex_enabled', value);
    notifyListeners();
  }

  Future<void> setQobuzEnabled(bool value) async {
    qobuzEnabled = value;
    await _prefs?.setBool('qobuz_enabled', value);
    notifyListeners();
  }

  Future<void> setYandexToken(String value) async {
    yandexToken = value.trim();
    await _prefs?.setString('yandex_token', yandexToken);
    if (yandexToken.isNotEmpty && !yandexEnabled) {
      yandexEnabled = true;
      await _prefs?.setBool('yandex_enabled', true);
    }
    notifyListeners();
  }

  Future<void> setQobuzToken(String value) async {
    qobuzToken = value.trim();
    await _prefs?.setString('qobuz_token', qobuzToken);
    if (qobuzToken.isNotEmpty && !qobuzEnabled) {
      qobuzEnabled = true;
      await _prefs?.setBool('qobuz_enabled', true);
    }
    notifyListeners();
  }

  Future<void> setQobuzAppCredentials(String appId, String appSecret) async {
    qobuzAppId = appId.trim();
    qobuzAppSecret = appSecret.trim();
    await _prefs?.setString('qobuz_app_id', qobuzAppId);
    await _prefs?.setString('qobuz_app_secret', qobuzAppSecret);
    notifyListeners();
  }

  Future<void> setAudioQuality(AudioQualityMode value) async {
    audioQuality = value;
    await _prefs?.setString('audio_quality', value.name);
    notifyListeners();
  }

  Future<void> setThemeType(AppThemeType value) async {
    themeType = value;
    await _prefs?.setString('theme_type', value.id);
    notifyListeners();
  }

  Future<void> setFullEqualizerAnimations(bool value) async {
    fullEqualizerAnimations = value;
    await _prefs?.setBool('full_eq_anim', value);
    notifyListeners();
  }

  Future<void> setLargeAnswerFont(bool value) async {
    largeAnswerFont = value;
    await _prefs?.setBool('large_answer_font', value);
    notifyListeners();
  }

  Future<void> setTracksPerRound(int value) async {
    tracksPerRound = value;
    await _prefs?.setInt('tracks_per_round', value);
    notifyListeners();
  }

  Future<void> setSkipIntroSilence(bool value) async {
    skipIntroSilence = value;
    await _prefs?.setBool('skip_intro_silence', value);
    notifyListeners();
  }

  Future<void> setShowOptionCovers(bool value) async {
    showOptionCovers = value;
    await _prefs?.setBool('show_option_covers', value);
    notifyListeners();
  }

  Future<void> setMusicVolume(double value) async {
    musicVolume = value.clamp(0.0, 1.0);
    await _prefs?.setDouble('music_volume', musicVolume);
    notifyListeners();
  }

  Future<void> setSfxVolume(double value) async {
    sfxVolume = value.clamp(0.0, 1.0);
    await _prefs?.setDouble('sfx_volume', sfxVolume);
    notifyListeners();
  }

  Future<void> setDuelAnswerSeconds(int value) async {
    duelAnswerSeconds = value.clamp(4, 10);
    await _prefs?.setInt('duel_answer_sec', duelAnswerSeconds);
    notifyListeners();
  }

  Future<void> setDuelErrorPenalty(bool value) async {
    duelErrorPenalty = value;
    await _prefs?.setBool('duel_error_penalty', value);
    notifyListeners();
  }

  Future<void> setDuelFlipTopAndroid(bool value) async {
    duelFlipTopAndroid = value;
    await _prefs?.setBool('duel_flip_top', value);
    notifyListeners();
  }

  Future<void> setDuelPlayerKeys(String p1, String p2) async {
    duelPlayer1Key = p1.toUpperCase();
    duelPlayer2Key = p2.toUpperCase();
    await _prefs?.setString('duel_p1_key', duelPlayer1Key);
    await _prefs?.setString('duel_p2_key', duelPlayer2Key);
    notifyListeners();
  }

  Future<void> setAutoCheckUpdates(bool value) async {
    autoCheckUpdates = value;
    await _prefs?.setBool('auto_check_updates', value);
    notifyListeners();
  }

  Future<void> setVerboseLogging(bool value) async {
    verboseLogging = value;
    await _prefs?.setBool('verbose_logging', value);
    notifyListeners();
  }
}
