import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';

class QobuzBundleCredentials {
  const QobuzBundleCredentials({required this.appId, required this.secrets});
  final String appId;
  final List<String> secrets;
}

class QobuzBundleParser {
  QobuzBundleParser._();

  static const String _webLoginUrl = 'https://play.qobuz.com/login';
  static const String _userAgent = 'MeloMania/1.0.0 (Flutter)';

  static Future<QobuzBundleCredentials?> fetchCredentials(
    http.Client client,
  ) async {
    final logger = AppLogger.instance;
    try {
      logger.debug('QOBUZ', 'Загрузка параметров из веб-плеера Qobuz...');
      final loginResp = await client
          .get(Uri.parse(_webLoginUrl), headers: const {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 12));
      if (loginResp.statusCode != 200) return null;

      final bundleMatch = RegExp(
        r'<script\s+src="(/resources/[^"]+/bundle\.js)"',
      ).firstMatch(loginResp.body);
      if (bundleMatch == null) {
        logger.warn('QOBUZ', 'Не найден путь к bundle.js');
        return null;
      }

      final bundleUrl = 'https://play.qobuz.com${bundleMatch.group(1)}';
      final bundleResp = await client
          .get(Uri.parse(bundleUrl), headers: const {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 20));
      if (bundleResp.statusCode != 200) return null;

      final bundle = bundleResp.body;
      final idMatch = RegExp(
        r'production:\{api:\{appId:"(\d+)",appSecret:"',
      ).firstMatch(bundle);
      final parsedId = idMatch?.group(1) ?? '';
      if (parsedId.isEmpty) {
        logger.warn('QOBUZ', 'Не удалось извлечь app_id Qobuz');
        return null;
      }

      final secrets = _extractSecrets(bundle);
      return QobuzBundleCredentials(appId: parsedId, secrets: secrets);
    } catch (e, st) {
      logger.error('QOBUZ', 'Сбой получения параметров веб-плеера', e, st);
      return null;
    }
  }

  static List<String> _extractSecrets(String bundle) {
    final secrets = <String>[];
    final seedRegex = RegExp(
      r'[a-z]\.initialSeed\("([\w=]+)",window\.utimezone\.([a-z]+)\)',
    );
    for (final m in seedRegex.allMatches(bundle)) {
      final seed = m.group(1)!;
      final tz = m.group(2)!;
      final tzCap = tz[0].toUpperCase() + tz.substring(1);
      final infoMatch = RegExp(
        'name:"[^"]*/$tzCap",info:"([\\w=]+)",extras:"([\\w=]+)"',
      ).firstMatch(bundle);
      if (infoMatch == null) continue;
      final combined = '$seed${infoMatch.group(1)!}${infoMatch.group(2)!}';
      if (combined.length <= 44) continue;
      try {
        final trimmed = combined.substring(0, combined.length - 44);
        final decoded = utf8.decode(base64Decode(trimmed));
        if (decoded.isNotEmpty && !secrets.contains(decoded)) {
          secrets.add(decoded);
        }
      } catch (_) {}
    }
    return secrets;
  }
}
