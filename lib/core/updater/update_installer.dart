import 'dart:convert';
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
      await _validateZipFile(targetPath);
      await _installWindowsZip(targetPath, tempDir.path, release.version);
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

  Future<void> _validateZipFile(String zipPath) async {
    final file = File(zipPath);
    if (!await file.exists()) {
      throw StateError('Скачанный архив обновления не найден.');
    }
    final size = await file.length();
    if (size < 512 * 1024) {
      throw StateError(
        'Архив обновления повреждён или скачан не полностью ($size байт).',
      );
    }
    final raf = await file.open();
    try {
      final header = await raf.read(2);
      if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
        throw StateError('Скачанный файл не является корректным ZIP-архивом.');
      }
    } finally {
      await raf.close();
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

  Future<void> _installWindowsZip(
    String zipPath,
    String tempRoot,
    String newVersion,
  ) async {
    final exeFile = File(Platform.resolvedExecutable);
    final appDir = exeFile.parent.path;
    final exeName = exeFile.uri.pathSegments.isNotEmpty
        ? exeFile.uri.pathSegments.last
        : AppConfig.windowsExeName;
    final sep = Platform.pathSeparator;

    final extractDir = '$tempRoot${sep}melomania_update_extract';
    final cfgPath = '$tempRoot${sep}melomania_update_cfg.txt';
    final psPath = '$tempRoot${sep}melomania_updater.ps1';
    final logPath = '$tempRoot${sep}melomania_updater.log';

    // Удаляем хвосты старого VBS-лаунчера, если остались от прошлых версий
    try {
      final oldVbs = File('$tempRoot${sep}melomania_updater.vbs');
      if (await oldVbs.exists()) await oldVbs.delete();
    } catch (_) {}

    final cfgLines = <String>[
      '$pid',
      zipPath,
      extractDir,
      appDir,
      exeName,
      logPath,
      psPath,
      cfgPath,
      newVersion,
    ];

    const psScript = r'''
param([string]$CfgPath)
$ErrorActionPreference = 'Stop'

$lines = [System.IO.File]::ReadAllLines($CfgPath, [System.Text.Encoding]::UTF8)
$targetPid  = [int]$lines[0]
$zipPath    = $lines[1]
$extractDir = $lines[2]
$appDir     = $lines[3]
$exeName    = $lines[4]
$logFile    = $lines[5]
$psSelf     = $lines[6]
$cfgSelf    = $lines[7]
$newVersion = $lines[8]

function Write-Log([string]$msg) {
  try {
    $ts = Get-Date -Format 'HH:mm:ss'
    [System.IO.File]::AppendAllText($logFile, "[$ts] $msg`r`n", [System.Text.Encoding]::UTF8)
  } catch {}
}

function Show-UpdateError([string]$message) {
  try {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show(
      "$message`r`n`r`nЛог обновления: $logFile",
      "MeloMania — ошибка обновления",
      [System.Windows.Forms.MessageBoxButtons]::OK,
      [System.Windows.Forms.MessageBoxIcon]::Error
    ) | Out-Null
  } catch {}
}

try {
  if ([System.IO.File]::Exists($logFile)) { [System.IO.File]::Delete($logFile) }
} catch {}

Write-Log "=== Update to v$newVersion started ==="
Write-Log "PID=$targetPid AppDir=$appDir Exe=$exeName"
Write-Log "ZipPath=$zipPath"

$updateOk = $false
$errorReason = ''

try {
  # 1. Ждём завершения процесса и при необходимости принудительно закрываем
  try {
    $proc = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
    if ($proc) {
      if (-not $proc.WaitForExit(5000)) {
        Write-Log "Process still alive after 5s, forcing termination"
        Stop-Process -Id $targetPid -Force -ErrorAction SilentlyContinue
      }
    }
  } catch {
    Write-Log "WaitForExit note: $_"
  }

  # 2. Ждём реального снятия блокировки с exe (до 12 сек)
  $targetExePath = Join-Path $appDir $exeName
  $unlocked = $false
  for ($i = 0; $i -lt 24; $i++) {
    if (-not [System.IO.File]::Exists($targetExePath)) {
      $unlocked = $true
      break
    }
    try {
      $fs = [System.IO.File]::Open($targetExePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
      $fs.Close()
      $unlocked = $true
      break
    } catch {
      Start-Sleep -Milliseconds 500
    }
  }
  Write-Log "Target exe unlocked=$unlocked"
  if (-not $unlocked) {
    throw "Файл $exeName остался заблокирован или нет прав на запись в папку $appDir."
  }

  # 3. Проверяем права на запись в папку приложения
  $probeFile = Join-Path $appDir '.melomania_write_probe'
  try {
    [System.IO.File]::WriteAllText($probeFile, 'ok')
    [System.IO.File]::Delete($probeFile)
  } catch {
    throw "Нет прав на запись в папку программы: $appDir"
  }

  # 4. Распаковка архива
  if (Test-Path -LiteralPath $extractDir) {
    Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
  }
  New-Item -ItemType Directory -Path $extractDir -Force | Out-Null

  Write-Log "Extracting ZIP..."
  try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)
  } catch {
    Write-Log ".NET ZipFile fallback to Expand-Archive: $_"
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force
  }

  # 5. Рекурсивный поиск нового exe на любой глубине папок
  $foundExe = Get-ChildItem -LiteralPath $extractDir -Filter $exeName -File -Recurse | Select-Object -First 1
  if (-not $foundExe) {
    $foundExe = Get-ChildItem -LiteralPath $extractDir -Filter '*.exe' -File -Recurse | Select-Object -First 1
  }
  if (-not $foundExe) {
    throw "Внутри архива обновления не найден исполняемый файл $exeName."
  }

  $srcRoot = $foundExe.DirectoryName
  $srcExeLen = $foundExe.Length
  Write-Log "Found new exe at $($foundExe.FullName) ($srcExeLen bytes)"

  # 6. Копирование поверх папки приложения (robocopy + резервный Copy-Item)
  $srcClean = $srcRoot.TrimEnd('\')
  $dstClean = $appDir.TrimEnd('\')
  Write-Log "Robocopy $srcClean -> $dstClean"
  & robocopy $srcClean $dstClean /E /IS /IT /R:6 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  $rc = $LASTEXITCODE
  Write-Log "Robocopy exit code: $rc"

  if ($rc -ge 8) {
    Write-Log "Robocopy error $rc, trying Copy-Item fallback"
    Get-ChildItem -LiteralPath $srcClean -Force | ForEach-Object {
      Copy-Item -LiteralPath $_.FullName -Destination $dstClean -Recurse -Force
    }
  }

  # 7. Сверка обновлённого exe после копирования
  $updatedExe = Get-Item -LiteralPath $targetExePath -ErrorAction Stop
  Write-Log "After copy exe size=$($updatedExe.Length) (expected=$srcExeLen)"
  if ($updatedExe.Length -ne $srcExeLen) {
    throw "Размер $exeName после копирования не совпал с архивом ($($updatedExe.Length) vs $srcExeLen)."
  }

  $updateOk = $true
  Write-Log "Update copy verified OK!"
} catch {
  $errorReason = "$_"
  Write-Log "FATAL ERROR: $errorReason"
} finally {
  Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
  if ($updateOk) {
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
  }
}

if ($updateOk) {
  $exePath = Join-Path $appDir $exeName
  Write-Log "Launching updated $exePath"
  Start-Process -FilePath $exePath -WorkingDirectory $appDir
} else {
  Show-UpdateError "Не удалось установить обновление v$newVersion.`r`nПричина: $errorReason"
}

Start-Sleep -Milliseconds 400
Remove-Item -LiteralPath $cfgSelf -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $psSelf -Force -ErrorAction SilentlyContinue
''';

    // UTF-8 config без BOM (читается явно как UTF8)
    await File(cfgPath).writeAsString(cfgLines.join('\n'), encoding: utf8, flush: true);

    // UTF-8 С BOM для PowerShell 5.1 (гарантирует правильную кириллицу в тексте и путях на Win7/10/11)
    final psBytes = <int>[
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(psScript.trimLeft().replaceAll('\n', '\r\n')),
    ];
    await File(psPath).writeAsBytes(psBytes, flush: true);

    AppLogger.instance.info(
      'UPDATER',
      'Запуск обновления Windows v$newVersion (direct powershell.exe)...',
    );
    await Process.start(
      'powershell.exe',
      [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        psPath,
        '-CfgPath',
        cfgPath,
      ],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}
