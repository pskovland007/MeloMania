import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../logger/app_logger.dart';
import '../network/shared_http_client.dart';
import 'release_info.dart';

enum UpdateCheckStatus { updateAvailable, upToDate, noReleases, error }

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    required this.message,
    this.release,
  });

  final UpdateCheckStatus status;
  final String message;
  final ReleaseInfo? release;
}

class GitHubReleaseApi {
  GitHubReleaseApi({http.Client? client})
      : _client = client ?? SharedHttpClient.instance;

  final http.Client _client;

  Future<UpdateCheckResult> checkForUpdates() async {
    final logger = AppLogger.instance;
    final uri = Uri.parse(AppConfig.latestReleaseApiUrl);
    logger.debug('UPDATER', 'GET $uri');

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': '${AppConfig.appName}/${AppConfig.appVersion}',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 404) {
        logger.info('UPDATER', 'Релизы на GitHub ещё не опубликованы');
        return const UpdateCheckResult(
          status: UpdateCheckStatus.noReleases,
          message: 'На GitHub пока нет опубликованных релизов.',
        );
      }

      if (response.statusCode != 200) {
        logger.warn('UPDATER', 'GitHub API вернул HTTP ${response.statusCode}');
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          message: 'Ошибка GitHub API (HTTP ${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final release = ReleaseInfo.fromGitHubJson(data);
      final newer = release.isNewerThan(AppConfig.appVersion);

      if (newer) {
        logger.info(
          'UPDATER',
          'Доступно обновление: v${release.version} (текущая v${AppConfig.appVersion})',
        );
        return UpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          message: 'Доступна новая версия v${release.version}',
          release: release,
        );
      }

      logger.info('UPDATER', 'Установлена актуальная версия v${AppConfig.appVersion}');
      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        message: 'Установлена актуальная версия v${AppConfig.appVersion}.',
        release: release,
      );
    } catch (e, st) {
      logger.error('UPDATER', 'Сбой проверки обновлений', e, st);
      return const UpdateCheckResult(
        status: UpdateCheckStatus.error,
        message: 'Не удалось связаться с GitHub. Проверьте подключение к сети.',
      );
    }
  }
}
