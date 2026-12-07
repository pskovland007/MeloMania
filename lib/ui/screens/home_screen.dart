import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/logger/app_logger.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/theme/app_theme_type.dart';
import '../../core/theme/theme_manager.dart';
import '../../core/updater/github_release_api.dart';
import '../widgets/brand_header.dart';
import '../widgets/themed_background.dart';
import '../widgets/update_dialog.dart';
import 'logs_screen.dart';
import 'settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.themeManager,
  });

  final SettingsStore settings;
  final ThemeManager themeManager;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _releaseApi = GitHubReleaseApi();
  bool _checkingUpdates = false;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          themeManager: widget.themeManager,
        ),
      ),
    );
  }

  void _openLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LogsScreen()),
    );
  }

  Future<void> _checkUpdates() async {
    setState(() => _checkingUpdates = true);
    final result = await _releaseApi.checkForUpdates();
    if (!mounted) return;
    setState(() => _checkingUpdates = false);

    if (result.status == UpdateCheckStatus.updateAvailable && result.release != null) {
      await UpdateDialog.show(context, result.release!);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  BrandHeader(
                    trailing: IconButton.filledTonal(
                      tooltip: 'Настройки',
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_rounded),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ThemedCard(
                    highlightBorder: true,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.verified_rounded, color: t.accentPrimary),
                            const SizedBox(width: 8),
                            Text(
                              'Этап 1 готов • v${AppConfig.appVersion}',
                              style: TextStyle(
                                color: t.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Каркас, 3 темы оформления, адаптивные настройки, файловый логгер '
                          'и автообновление с GitHub активны и готовы к проверке.',
                          style: TextStyle(color: t.textSecondary, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppThemeType.values.map((type) {
                            return ChoiceChip(
                              label: Text(type.title),
                              selected: widget.themeManager.currentType == type,
                              onSelected: (_) {
                                widget.themeManager.setTheme(type);
                                AppLogger.instance.info('HOME', 'Смена темы: ${type.title}');
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: _openSettings,
                        style: FilledButton.styleFrom(
                          backgroundColor: t.accentPrimary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Настройки'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openLogs,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        ),
                        icon: const Icon(Icons.article_outlined),
                        label: const Text('Журнал логов'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _checkingUpdates ? null : _checkUpdates,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        ),
                        icon: _checkingUpdates
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.system_update_alt_rounded),
                        label: const Text('Обновления'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ThemedCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Следующие этапы',
                            style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        _roadmapTile(t, Icons.cloud_sync_rounded, 'Этап 2 — Яндекс Музыка и Qobuz'),
                        _roadmapTile(t, Icons.graphic_eq_rounded, 'Этап 3 — Аудиодвижок, Соло и МАНИЯ ×2'),
                        _roadmapTile(t, Icons.sports_esports_rounded, 'Этап 4 — Режим на двоих (MeloDuel)'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roadmapTile(AppThemeTokens t, IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: t.accentSecondary, size: 19),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(color: t.textSecondary, fontSize: 13))),
        ],
      ),
    );
  }
}
