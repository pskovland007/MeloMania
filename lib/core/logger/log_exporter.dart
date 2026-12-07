import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'app_logger.dart';

class LogExporter {
  LogExporter._();

  static Future<void> copyToClipboard() async {
    final text = AppLogger.instance.fullText;
    await Clipboard.setData(ClipboardData(text: text));
    AppLogger.instance.info('LOGGER', 'Лог скопирован в буфер обмена');
  }

  static Future<String> exportLogFile() async {
    final logger = AppLogger.instance;
    final sourceFile = logger.logFile;
    if (sourceFile == null || !await sourceFile.exists()) {
      throw StateError('Файл журнала ещё не создан');
    }

    if (Platform.isAndroid) {
      await Share.shareXFiles(
        [XFile(sourceFile.path)],
        subject: 'Журнал ошибок MeloMania',
        text: 'Файл логов приложения MeloMania',
      );
      logger.info('LOGGER', 'Открыт системный диалог отправки файла лога');
      return sourceFile.path;
    }

    final targetDir =
        await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final outPath =
        '${targetDir.path}${Platform.pathSeparator}melomania_$stamp.log';
    await sourceFile.copy(outPath);

    if (Platform.isWindows) {
      await Process.start('explorer.exe', ['/select,', outPath]);
    }
    logger.info('LOGGER', 'Лог экспортирован: $outPath');
    return outPath;
  }
}
