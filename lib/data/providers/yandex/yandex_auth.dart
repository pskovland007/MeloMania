import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../../core/storage/settings_store.dart';
import '../music_provider.dart';

class YandexAuth {
  YandexAuth(this._settings, {http.Client? client})
      : _client = client ?? http.Client();

  static const String apiBase = 'https://api.music.yandex.net';
  static const String clientHeader = 'YandexMusicAndroid/24023621';

  final SettingsStore _settings;
  final http.Client _client;
  String? _cachedUid;

  String get cleanToken {
    var token = _settings.yandexToken.trim();
    if (token.toLowerCase().startsWith('oauth ')) {
      token = token.substring(6).trim();
    }
    return token;
  }

  bool get hasToken => cleanToken.isNotEmpty;
  String? get cachedUid => _cachedUid;

  Map<String, String> buildHeaders() => {
        'Authorization': 'OAuth $cleanToken',
        'X-Yandex-Music-Client': clientHeader,
        'Accept-Language': 'ru',
        'Accept': 'application/json',
        'User-Agent': 'Yandex-Music-API',
      };

  Future<AuthCheckResult> verifyAuth() async {
    final logger = AppLogger.instance;
    if (!hasToken) {
      return const AuthCheckResult(
        isValid: false,
        message: 'Токен Яндекс Музыки не указан.',
      );
    }

    final uri = Uri.parse('$apiBase/account/status');
    logger.debug('YANDEX', 'GET $uri');

    try {
      final response = await _client
          .get(uri, headers: buildHeaders())
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 401 || response.statusCode == 403) {
        logger.warn('YANDEX', 'Токен отклонён (HTTP ${response.statusCode})');
        return const AuthCheckResult(
          isValid: false,
          message: 'Недействительный или просроченный OAuth-токен.',
        );
      }
      if (response.statusCode != 200) {
        logger.warn('YANDEX', 'account/status HTTP ${response.statusCode}');
        return AuthCheckResult(
          isValid: false,
          message: 'Ошибка API Яндекс Музыки (HTTP ${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final account = (json['result'] as Map<String, dynamic>?)?['account']
          as Map<String, dynamic>?;
      final uid = account?['uid']?.toString();
      if (uid == null || uid.isEmpty) {
        return const AuthCheckResult(
          isValid: false,
          message: 'Не удалось получить данные аккаунта.',
        );
      }

      _cachedUid = uid;
      final name = (account?['displayName'] as String?)?.trim() ??
          (account?['fullName'] as String?)?.trim() ??
          (account?['login'] as String?)?.trim() ??
          'UID $uid';
      logger.info('YANDEX', 'Авторизация успешна: $name');
      return AuthCheckResult(
        isValid: true,
        accountName: name,
        message: 'Подключено: $name',
      );
    } catch (e, st) {
      logger.error('YANDEX', 'Сбой проверки токена', e, st);
      return const AuthCheckResult(
        isValid: false,
        message: 'Сетевая ошибка при подключении к Яндекс Музыке.',
      );
    }
  }
}
