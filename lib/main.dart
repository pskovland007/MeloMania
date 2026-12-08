import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'app.dart';
import 'core/logger/app_logger.dart';
import 'core/storage/settings_store.dart';
import 'core/theme/theme_manager.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      MediaKit.ensureInitialized();

      final settings = SettingsStore();
      await settings.init();
      await AppLogger.instance.init(verbose: settings.verboseLogging);

      ErrorWidget.builder = (details) {
        return Material(
          color: const Color(0xFF0E131F),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Ошибка интерфейса:\n${details.exceptionAsString()}',
                  style: const TextStyle(color: Color(0xFFFB7185), fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      };

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        AppLogger.instance.error(
          'FLUTTER',
          details.exceptionAsString(),
          null,
          details.stack,
        );
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        AppLogger.instance.error(
          'PLATFORM',
          'Необработанная ошибка платформы',
          error,
          stack,
        );
        return true;
      };

      final themeManager = ThemeManager(settings);
      AppLogger.instance.info(
        'APP',
        'Запуск MeloMania (тема: ${themeManager.currentType.title})',
      );

      runApp(MeloManiaApp(settings: settings, themeManager: themeManager));
    },
    (error, stack) {
      AppLogger.instance.error('ZONE', 'Необработанное исключение Dart', error, stack);
    },
  );
}
