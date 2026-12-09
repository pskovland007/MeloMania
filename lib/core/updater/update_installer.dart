import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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

  String _encodeUtf16LeBase64(String command) {
    final units = command.codeUnits;
    final bytes = Uint8List(units.length * 2);
    for (var i = 0; i < units.length; i++) {
      bytes[i * 2] = units[i] & 0xFF;
      bytes[i * 2 + 1] = (units[i] >> 8) & 0xFF;
    }
    return base64Encode(bytes);
  }

  Future<void> _installWindowsZip(String zipPath, String tempRoot) async {
    final appDir = File(Platform.resolvedExecutable).parent.path;
    final sep = Platform.pathSeparator;
    final extractDir = '$tempRoot${sep}melomania_update_extract';
    final cfgPath = '$tempRoot${sep}melomania_update_cfg.txt';
    final psPath = '$tempRoot${sep}melomania_updater.ps1';
    final vbsPath = '$tempRoot${sep}melomania_updater.vbs';
    final logPath = '$tempRoot${sep}melomania_updater.log';

    // Line-based UTF-8 config works identically on PowerShell 2.0 (Win7) through 7.x (Win11)
    final cfgLines = <String>[
      '$pid',
      zipPath,
      extractDir,
      appDir,
      AppConfig.windowsExeName,
      logPath,
      vbsPath,
      psPath,
      cfgPath,
    ];

    // Pure 7-bit ASCII PowerShell script — immune to Windows-1251/UTF-8 BOM issues
    const psScript = r'''
param([string]$CfgPath)
$ErrorActionPreference = 'Continue'

$lines = [System.IO.File]::ReadAllLines($CfgPath, [System.Text.Encoding]::UTF8)
$targetPid = [int]$lines[0]
$zipPath = $lines[1]
$extractDir = $lines[2]
$appDir = $lines[3]
$exeName = $lines[4]
$logFile = $lines[5]
$vbsPath = $lines[6]
$psPath = $lines[7]
$cfgSelf = $lines[8]

function Write-Log([string]$msg) {
  try {
    $ts = Get-Date -Format 'HH:mm:ss'
    [System.IO.File]::AppendAllText($logFile, "[$ts] $msg`r`n", [System.Text.Encoding]::UTF8)
  } catch {}
}

try {
  if ([System.IO.File]::Exists($logFile)) { [System.IO.File]::Delete($logFile) }
} catch {}

Write-Log "Update start PID=$targetPid AppDir=$appDir"

try {
  try {
    $proc = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
    if ($proc) {
      if (-not $proc.WaitForExit(5000)) {
        Write-Log "Process alive after 5s, forcing stop"
        Stop-Process -Id $targetPid -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 700
      }
    }
  } catch {
    Write-Log "Wait note: $_"
  }

  Start-Sleep -Milliseconds 400

  if (Test-Path -LiteralPath $extractDir) {
    Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
  }
  New-Item -ItemType Directory -Path $extractDir -Force | Out-Null

  Write-Log "Extracting $zipPath"
  try {
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force -ErrorAction Stop
  } catch {
    Write-Log "Fallback to .NET ZipFile"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)
  }

  $srcRoot = $extractDir
  $items = Get-ChildItem -LiteralPath $extractDir -Force
  if ($items.Count -eq 1 -and $items[0].PSIsContainer) {
    $srcRoot = $items[0].FullName
  }

  $srcClean = $srcRoot.TrimEnd('\')
  $dstClean = $appDir.TrimEnd('\')
  Write-Log "Copying $srcClean -> $dstClean"
  & robocopy $srcClean $dstClean /E /IS /IT /R:5 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  $rc = $LASTEXITCODE
  Write-Log "Robocopy exit code: $rc"
  if ($rc -ge 8) {
    Write-Log "Robocopy failed, trying Copy-Item fallback"
    Copy-Item -Path (Join-Path $srcClean '*') -Destination $dstClean -Recurse -Force -ErrorAction SilentlyContinue
  }

  Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
  Write-Log "Update copy finished"
} catch {
  Write-Log "Update error: $_"
} finally {
  $exePath = Join-Path $appDir $exeName
  Write-Log "Relaunching $exePath"
  try {
    if (Test-Path -LiteralPath $exePath) {
      Start-Process -FilePath $exePath -WorkingDirectory $appDir
    }
  } catch {
    Write-Log "Relaunch error: $_"
  }
  Start-Sleep -Milliseconds 500
  Remove-Item -LiteralPath $vbsPath -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $cfgSelf -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $psPath -Force -ErrorAction SilentlyContinue
}
''';

    String escPs(String s) => s.replaceAll("'", "''");
    final psInvoke = "& '${escPs(psPath)}' -CfgPath '${escPs(cfgPath)}'";
    final encodedCmd = _encodeUtf16LeBase64(psInvoke);

    // Pure 7-bit ASCII VBS launcher — never mangles Cyrillic usernames or paths
    final vbsScript = [
      'Set shell = CreateObject("WScript.Shell")',
      'cmd = "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand $encodedCmd"',
      'shell.Run cmd, 0, False',
    ].join('\r\n');

    await File(cfgPath).writeAsString(cfgLines.join('\n'), encoding: utf8, flush: true);
    await File(psPath).writeAsString(psScript.trimLeft(), encoding: ascii, flush: true);
    await File(vbsPath).writeAsString(vbsScript, encoding: ascii, flush: true);

    AppLogger.instance.info('UPDATER', 'Запуск тихого Unicode-safe обновления Windows...');
    await Process.start(
      'wscript.exe',
      ['//B', '//Nologo', vbsPath],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}
