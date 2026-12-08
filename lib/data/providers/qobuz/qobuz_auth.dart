import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../../core/storage/settings_store.dart';
import '../music_provider.dart';
import 'qobuz_bundle_parser.dart';

class QobuzAuth {
  QobuzAuth(this._settings, {http.Client? client})
      : _client = client ?? http.Client();

  static const String apiBase = 'https://www.qobuz.com/api.json/0.2';
  static const String _userAgent = 'MeloMania/1.0.0 (Flutter)';

  final SettingsStore _settings;
  final http.Client _client;
  final List<String> _candidateSecrets = [];

  String get userToken => _settings.qobuzToken.trim();
  bool get hasToken => userToken.isNotEmpty;
  String get appId => _settings.qobuzAppId.trim();

  List<String> get candidateSecrets {
    final ordered = <String>[];
    final saved = _settings.qobuzAppSecret.trim();
    if (saved.isNotEmpty) ordered.add(saved);
    for (final s in _candidateSecrets) {
      if (!ordered.contains(s)) ordered.add(s);
    }
    return ordered;
  }

  Map<String, String> buildHeaders({bool withUserToken = true}) => {
        'X-App-Id': appId,
        if (withUserToken && hasToken) 'X-User-Auth-Token': userToken,
        'User-Agent': _userAgent,
        'Accept': 'application/json',
      };

  Future<bool> ensureAppCredentials({bool forceRefresh = false}) async {
    if (!forceRefresh && appId.isNotEmpty && candidateSecrets.isNotEmpty) {
      return true;
    }
    final creds = await QobuzBundleParser.fetchCredentials(_client);
    if (creds == null) return false;

    _candidateSecrets
      ..clear()
      ..addAll(creds.secrets);
    final primary =
        creds.secrets.isNotEmpty ? creds.secrets.first : _settings.qobuzAppSecret;
    await _settings.setQobuzAppCredentials(creds.appId, primary);
    AppLogger.instance.info(
      'QOBUZ',
      'Параметры клиента обновлены (app_id=${creds.appId}, ключей: ${creds.secrets.length})',
    );
    return true;
  }

  Future<void> rememberWorkingSecret(String secret) async {
    if (secret.isEmpty || secret == _settings.qobuzAppSecret) return;
    await _settings.setQobuzAppCredentials(appId, secret);
  }

  Future<AuthCheckResult> verifyAuth() async {
    final logger = AppLogger.instance;
    if (!hasToken) {
      return const AuthCheckResult(
        isValid: false,
        message: 'Токен Qobuz (user_auth_token) не указан.',
      );
    }
    if (!await ensureAppCredentials()) {
      return const AuthCheckResult(
        isValid: false,
        message: 'Не удалось получить параметры клиента Qobuz.',
      );
    }

    final uri = Uri.parse('$apiBase/playlist/getFeatured').replace(
      queryParameters: {'type': 'editor-picks', 'limit': '1'},
    );
    try {
      final resp = await _client
          .get(uri, headers: buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        logger.warn('QOBUZ', 'Токен отклонён (HTTP ${resp.statusCode})');
        return const AuthCheckResult(
          isValid: false,
          message: 'Недействительный или просроченный user_auth_token.',
        );
      }
      if (resp.statusCode != 200) {
        return AuthCheckResult(
          isValid: false,
          message: 'Ошибка API Qobuz (HTTP ${resp.statusCode}).',
        );
      }
      final label = await _fetchUserLabel() ?? 'Qobuz аккаунт';
      logger.info('QOBUZ', 'Авторизация успешна: $label');
      return AuthCheckResult(isValid: true, accountName: label, message: 'Подключено: $label');
    } catch (e, st) {
      logger.error('QOBUZ', 'Сбой проверки токена Qobuz', e, st);
      return const AuthCheckResult(
        isValid: false,
        message: 'Сетевая ошибка при подключении к Qobuz.',
      );
    }
  }

  Future<AuthCheckResult> loginWithCredentials(String email, String password) async {
    final logger = AppLogger.instance;
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return const AuthCheckResult(isValid: false, message: 'Укажите email и пароль Qobuz.');
    }
    if (!await ensureAppCredentials()) {
      return const AuthCheckResult(
        isValid: false,
        message: 'Не удалось получить параметры клиента Qobuz.',
      );
    }

    final passwordHash = md5.convert(utf8.encode(password)).toString();
    final uri = Uri.parse('$apiBase/user/login').replace(
      queryParameters: {'email': cleanEmail, 'password': passwordHash},
    );
    try {
      final resp = await _client
          .get(uri, headers: buildHeaders(withUserToken: false))
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        logger.warn('QOBUZ', 'Ошибка входа по паролю (HTTP ${resp.statusCode})');
        return const AuthCheckResult(isValid: false, message: 'Неверный email или пароль Qobuz.');
      }

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final token = (json['user_auth_token'] as String? ?? '').trim();
      if (token.isEmpty) {
        return const AuthCheckResult(isValid: false, message: 'Qobuz не вернул user_auth_token.');
      }

      await _settings.setQobuzToken(token);
      final user = json['user'] as Map<String, dynamic>?;
      final name = (user?['display_name'] as String?)?.trim() ??
          (user?['login'] as String?)?.trim() ??
          cleanEmail;
      logger.info('QOBUZ', 'Получен и сохранён токен для: $name');
      return AuthCheckResult(isValid: true, accountName: name, message: 'Вход выполнен: $name');
    } catch (e, st) {
      logger.error('QOBUZ', 'Сбой входа по email/паролю', e, st);
      return const AuthCheckResult(isValid: false, message: 'Сетевая ошибка при входе в Qobuz.');
    }
  }

  Future<String?> _fetchUserLabel() async {
    try {
      final resp = await _client
          .get(Uri.parse('$apiBase/user/get'), headers: buildHeaders())
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      return (json['display_name'] as String?)?.trim() ??
          (json['login'] as String?)?.trim();
    } catch (_) {
      return null;
    }
  }
}
