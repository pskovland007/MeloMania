import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';

enum LogLevel { debug, info, warn, error }

class AppLogger extends ChangeNotifier {
  AppLogger._();

  static final AppLogger instance = AppLogger._();
  static const Duration _flushDelay = Duration(milliseconds: 450);

  final List<String> _lines = [];
  File? _logFile;
  bool verboseEnabled = false;
  bool _dirty = false;
  Timer? _flushTimer;
  Future<void> _writeChain = Future<void>.value();

  List<String> get lines => List.unmodifiable(_lines);
  File? get logFile => _logFile;
  String get fullText => _lines.join('\n');

  Future<void> init({bool verbose = false}) async {
    verboseEnabled = verbose;
    try {
      final dir = await getApplicationSupportDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _logFile = File('${dir.path}${Platform.pathSeparator}${AppConfig.logFileName}');
      if (await _logFile!.exists()) {
        final existing = await _logFile!.readAsLines();
        _lines
          ..clear()
          ..addAll(_trimLines(existing));
      }
      info(
        'LOGGER',
        'Логгер инициализирован (${Platform.operatingSystem}, v${AppConfig.appVersion})',
      );
    } catch (e) {
      debugPrint('AppLogger init failed: $e');
    }
  }

  void debug(String module, String message) {
    if (!verboseEnabled) return;
    _record(LogLevel.debug, module, message);
  }

  void info(String module, String message) => _record(LogLevel.info, module, message);

  void warn(String module, String message) => _record(LogLevel.warn, module, message);

  void error(String module, String message, [Object? err, StackTrace? stack]) {
    final buffer = StringBuffer(message);
    if (err != null) buffer.write(' | $err');
    if (stack != null) {
      final topFrames = stack.toString().split('\n').take(4).join(' -> ');
      buffer.write(' | $topFrames');
    }
    _record(LogLevel.error, module, buffer.toString(), immediateFlush: true);
  }

  Future<void> clear() async {
    _lines.clear();
    notifyListeners();
    await flushNow();
    info('LOGGER', 'Журнал очищен пользователем');
  }

  Future<void> flushNow() {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_logFile == null) return Future<void>.value();
    _dirty = false;
    final snapshot = _lines.isEmpty ? '' : '${_lines.join('\n')}\n';
    final file = _logFile!;
    _writeChain = _writeChain.then((_) async {
      try {
        await file.writeAsString(snapshot, flush: true);
      } catch (e) {
        debugPrint('AppLogger write failed: $e');
      }
    });
    return _writeChain;
  }

  static String maskTokens(String raw) {
    var result = raw;
    result = result.replaceAllMapped(
      RegExp(r'(y0_[A-Za-z0-9_\-]{6,}|AQAD[A-Za-z0-9_\-]{6,})'),
      (m) => _maskMatch(m.group(0)!),
    );
    result = result.replaceAllMapped(
      RegExp(
        r'((?:token|oauth|authorization|bearer|user_auth_token|request_sig|password)\s*[:=]\s*["\x27]?)([A-Za-z0-9._\-]{8,})',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}${_maskMatch(m.group(2)!)}',
    );
    return result;
  }

  static String _maskMatch(String token) {
    if (token.length <= 8) return '***';
    return '${token.substring(0, 6)}***${token.substring(token.length - 3)}';
  }

  void _record(
    LogLevel level,
    String module,
    String message, {
    bool immediateFlush = false,
  }) {
    final now = DateTime.now();
    final ts = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
    final safeMsg = maskTokens(message).replaceAll('\n', ' ');
    final line = '[$ts] [${level.name.toUpperCase()}] [$module] $safeMsg';

    _lines.add(line);
    if (_lines.length > AppConfig.maxLogLines) {
      _lines.removeRange(0, _lines.length - AppConfig.maxLogLines);
    }
    notifyListeners();
    if (immediateFlush) {
      unawaited(flushNow());
    } else {
      _scheduleFlush();
    }
  }

  List<String> _trimLines(List<String> source) {
    if (source.length <= AppConfig.maxLogLines) return source;
    return source.sublist(source.length - AppConfig.maxLogLines);
  }

  void _scheduleFlush() {
    if (_logFile == null) return;
    _dirty = true;
    if (_flushTimer?.isActive ?? false) return;
    _flushTimer = Timer(_flushDelay, () {
      if (_dirty) unawaited(flushNow());
    });
  }
}
