import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/logger/app_logger.dart';
import '../../../../core/storage/settings_store.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/updater/github_release_api.dart';
import '../../../widgets/themed_background.dart';
import '../../../widgets/update_dialog.dart';
import '../../logs_screen.dart';

class SystemSettingsTab extends StatefulWidget {
  const SystemSettingsTab({super.key, required this.settings});

  final SettingsStore settings;

  @override
  State<SystemSettingsTab> createState() => _SystemSettingsTabState();
}

class _SystemSettingsTabState extends State<SystemSettingsTab> {
  final _releaseApi = GitHubReleaseApi();
  bool _checkingUpdate = false;
  int _cacheBytes = 0;

  @override
  void initState() {
    super.initState();
    _refreshCacheSize();
  }

  Future<void> _refreshCacheSize() async {
    try {
      final dir = await getTemporaryDirectory();
      var total = 0;
      if (await dir.exists()) {
        await for (final entity in dir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            total += await entity.length();
          }
        }
      }
      if (mounted) setState(() => _cacheBytes = total);
    } catch (_) {}
  }

  Future<void> _clearCache() async {
    try {
      final dir = await getTemporaryDirectory();
      if (await dir.exists()) {
        await for (final entity in dir.list(followLinks: false)) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
      AppLogger.instance.info('SYSTEM', 'Временный кэш очищен');
      await _refreshCacheSize();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Кэш успешно очищен')),
        );
      }
    } catch (e, st) {
      AppLogger.instance.error('SYSTEM', 'Ошибка очистки кэша', e, st);
    }
  }

  Future<void> _checkUpdates() async {
    setState(() => _checkingUpdate = true);
    final result = await _releaseApi.checkForUpdates();
    if (!mounted) return;
    setState(() => _checkingUpdate = false);

    if (result.status == UpdateCheckStatus.updateAvailable && result.release != null) {
      await UpdateDialog.show(context, result.release!);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes Б';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} КБ';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} МБ';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final s = widget.settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Обновления GitHub',
                          style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Текущая версия: v${AppConfig.appVersion} • ${AppConfig.githubOwner}/${AppConfig.githubRepo}',
                          style: TextStyle(color: t.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Автопроверка обновлений при старте'),
                value: s.autoCheckUpdates,
                onChanged: s.setAutoCheckUpdates,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _checkingUpdate ? null : _checkUpdates,
                icon: _checkingUpdate
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(_checkingUpdate ? 'Проверка...' : 'Проверить обновления'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Диагностика и журнал',
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Подробный лог (DEBUG)'),
                subtitle: Text(
                  'Записывает сетевые запросы с маскировкой токенов',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
                value: s.verboseLogging,
                onChanged: (v) async {
                  await s.setVerboseLogging(v);
                  AppLogger.instance.verboseEnabled = v;
                  AppLogger.instance.info('LOGGER', 'Подробный режим DEBUG: ${v ? 'вкл' : 'выкл'}');
                },
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const LogsScreen()),
                  );
                },
                icon: const Icon(Icons.article_outlined),
                label: const Text('Открыть журнал логов'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ThemedCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Временный кэш',
                      style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Занято: ${_formatBytes(_cacheBytes)}',
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _clearCache,
                icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                label: const Text('Очистить кэш'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
