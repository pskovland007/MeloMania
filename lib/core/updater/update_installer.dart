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
    final psPath = '$tempRoot${Platform.pathSeparator}melomania_updater.ps1';
    final vbsPath = '$tempRoot${Platform.pathSeparator}melomania_updater.vbs';
    final logPath = '$tempRoot${Platform.pathSeparator}melomania_updater.log';
    final currentPid = pid;

    String escPs(String s) => s.replaceAll("'", "''");
    String escVbs(String s) => s.replaceAll('"', '""');

    final psLines = <String>[
      r"$ErrorActionPreference = 'Continue'",
      '\$targetPid = $currentPid',
      "\$zipPath = '${escPs(zipPath)}'",
      "\$extractDir = '${escPs(extractDir)}'",
      "\$appDir = '${escPs(appDir)}'",
      "\$exeName = '${escPs(AppConfig.windowsExeName)}'",
      "\$logFile = '${escPs(logPath)}'",
      r'function Log($msg) {',
      r"  $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $msg",
      r'  Add-Content -Path $logFile -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue',
      r'}',
      r'Remove-Item -LiteralPath $logFile -Force -ErrorAction SilentlyContinue',
      r'Log "Start update PID=$targetPid AppDir=$appDir"',
      r'try {',
      r'  $proc = Get-Process -Id $targetPid -ErrorAction SilentlyContinue',
      r'  if ($proc) {',
      r'    if (-not $proc.WaitForExit(4000)) {',
      r'      Log "Process still running after 4s, forcing stop"',
      r'      Stop-Process -Id $targetPid -Force -ErrorAction SilentlyContinue',
      r'      Start-Sleep -Milliseconds 600',
      r'    }',
      r'  }',
      r'} catch {',
      r'  Log "WaitForExit note: $_"',
      r'}',
      r'if (Test-Path -LiteralPath $extractDir) {',
      r'  Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue',
      r'}',
      r'New-Item -ItemType Directory -Path $extractDir -Force | Out-Null',
      r'Log "Extracting archive..."',
      r'try {',
      r'  Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force -ErrorAction Stop',
      r'} catch {',
      r'  Log "Fallback to .NET ZipFile (Win7)"',
      r'  Add-Type -AssemblyName System.IO.Compression.FileSystem',
      r'  [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)',
      r'}',
      r'$srcRoot = $extractDir',
      r'$items = Get-ChildItem -LiteralPath $extractDir -Force',
      r'if ($items.Count -eq 1 -and $items[0].PSIsContainer) {',
      r'  $srcRoot = $items[0].FullName',
      r'}',
      r'Log "Copying files from $srcRoot to $appDir"',
      r"$srcClean = $srcRoot.TrimEnd('\')",
      r"$dstClean = $appDir.TrimEnd('\')",
      r'& robocopy "$srcClean" "$dstClean" /E /IS /IT /R:5 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null',
      r'Log "Robocopy exit code: $LASTEXITCODE"',
      r'Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue',
      r'Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue',
      r'$exePath = Join-Path $appDir $exeName',
      r'Log "Launching $exePath"',
      r'Start-Process -FilePath $exePath -WorkingDirectory $appDir',
      r'Start-Sleep -Milliseconds 400',
      "Remove-Item -LiteralPath '${escPs(vbsPath)}' -Force -ErrorAction SilentlyContinue",
      "Remove-Item -LiteralPath '${escPs(psPath)}' -Force -ErrorAction SilentlyContinue",
    ];

    final vbsLines = <String>[
      'Set shell = CreateObject("WScript.Shell")',
      'cmd = "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File " & Chr(34) & "${escVbs(psPath)}" & Chr(34)',
      'shell.Run cmd, 0, False',
    ];

    await File(psPath).writeAsString(psLines.join('\r\n'), flush: true);
    await File(vbsPath).writeAsString(vbsLines.join('\r\n'), flush: true);
    AppLogger.instance.info('UPDATER', 'Запуск тихого обновления Windows...');
    await Process.start(
      'wscript.exe',
      ['//B', '//Nologo', vbsPath],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}
