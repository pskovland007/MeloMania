import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';
import '../logger/app_logger.dart';
import 'release_info.dart';

typedef DownloadProgressCallback = void Function(double progress);

class UpdateInstaller {
  Future<void> downloadAndInstall(
    ReleaseInfo release, {
    required DownloadProgressCallback onProgress,
  }) async {
    final logger = AppLogger.instance;
    final url = Platform.isAndroid
        ? release.androidApkUrl
        : Platform.isWindows
            ? release.windowsZipUrl
            : null;

    if (url == null || url.isEmpty) {
      throw StateError('В релизе v${release.version} нет файла для этой платформы.');
    }

    final tempDir = await getTemporaryDirectory();
    final ext = Platform.isAndroid ? 'apk' : 'zip';
    final targetPath =
        '${tempDir.path}${Platform.pathSeparator}MeloMania-v${release.version}.$ext';

    logger.info('UPDATER', 'Скачивание обновления v${release.version}...');
    await _downloadFile(url, targetPath, onProgress);
    logger.info('UPDATER', 'Файл скачан: $targetPath');

    if (Platform.isAndroid) {
      await _installAndroidApk(targetPath);
    } else if (Platform.isWindows) {
      await _installWindowsZip(targetPath, tempDir.path);
    }
  }

  Future<void> _downloadFile(
    String url,
    String savePath,
    DownloadProgressCallback onProgress,
  ) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['User-Agent'] = '${AppConfig.appName}/${AppConfig.appVersion}';
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode} при скачивании файла');
      }

      final total = response.contentLength ?? 0;
      var received = 0;
      final file = File(savePath);
      final sink = file.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      onProgress(1.0);
    } finally {
      client.close();
    }
  }

  Future<void> _installAndroidApk(String apkPath) async {
    final result = await OpenFilex.open(
      apkPath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      AppLogger.instance.warn('UPDATER', 'Установщик APK: ${result.message}');
      throw StateError(
        'Не удалось запустить установку APK (${result.message}). '
        'Проверьте разрешение на установку из неизвестных источников.',
      );
    }
  }

  Future<void> _installWindowsZip(String zipPath, String tempRoot) async {
    final appDir = File(Platform.resolvedExecutable).parent.path;
    final extractDir = '$tempRoot${Platform.pathSeparator}melomania_update_extract';
    final scriptPath = '$tempRoot${Platform.pathSeparator}melomania_updater.bat';
    final currentPid = pid;

    final script = '''@echo off
chcp 65001 >nul
setlocal
set "PID=$currentPid"
set "ZIP=$zipPath"
set "EXTRACT=$extractDir"
set "APPDIR=$appDir"
set "EXE=${AppConfig.windowsExeName}"

:waitloop
tasklist /FI "PID eq %PID%" 2>NUL | find /I "%PID%" >NUL
if "%ERRORLEVEL%"=="0" (
  ping 127.0.0.1 -n 2 >nul
  goto waitloop
)

if exist "%EXTRACT%" rmdir /s /q "%EXTRACT%"
mkdir "%EXTRACT%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Expand-Archive -LiteralPath '%ZIP%' -DestinationPath '%EXTRACT%' -Force -ErrorAction Stop } catch { Add-Type -AssemblyName System.IO.Compression.FileSystem; [System.IO.Compression.ZipFile]::ExtractToDirectory('%ZIP%', '%EXTRACT%') }"
xcopy "%EXTRACT%\\*" "%APPDIR%\\" /E /Y /I /Q >nul
rmdir /s /q "%EXTRACT%"
del /f /q "%ZIP%" >nul 2>&1
start "" "%APPDIR%\\%EXE%"
del "%~f0"
''';

    await File(scriptPath).writeAsString(script, flush: true);
    AppLogger.instance.info('UPDATER', 'Запуск фонового скрипта обновления Windows...');
    await Process.start(
      'cmd.exe',
      ['/c', scriptPath],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}
