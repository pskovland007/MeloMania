import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/settings_store.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_manager.dart';
import '../../../data/providers/provider_registry.dart';
import '../../widgets/themed_background.dart';
import 'tabs/gameplay_settings_tab.dart';
import 'tabs/sources_settings_tab.dart';
import 'tabs/system_settings_tab.dart';
import 'tabs/theme_settings_tab.dart';

class _SectionMeta {
  const _SectionMeta(this.title, this.subtitle, this.icon);
  final String title;
  final String subtitle;
  final IconData icon;
}

const _sections = [
  _SectionMeta('Источники музыки', 'Яндекс Музыка, Qobuz и качество', Icons.library_music_rounded),
  _SectionMeta('Оформление', 'Стекло / Неон / Винил и шрифты', Icons.palette_rounded),
  _SectionMeta('Игра и звук', 'Длина раунда, громкость и дуэль', Icons.tune_rounded),
  _SectionMeta('Система и логи', 'Обновления GitHub, журнал и кэш', Icons.settings_suggest_rounded),
];

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.themeManager,
    required this.registry,
    this.initialTab = 0,
  });

  final SettingsStore settings;
  final ThemeManager themeManager;
  final ProviderRegistry registry;
  final int initialTab;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTab.clamp(0, _sections.length - 1);
  }

  Widget _tab(int index) => switch (index) {
        0 => SourcesSettingsTab(settings: widget.settings, registry: widget.registry),
        1 => ThemeSettingsTab(settings: widget.settings, themeManager: widget.themeManager),
        2 => GameplaySettingsTab(settings: widget.settings),
        _ => SystemSettingsTab(settings: widget.settings),
      };

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text('Настройки')),
        body: ThemedBackground(
          child: SafeArea(child: isWide ? _desktop(t) : _mobile(t)),
        ),
      ),
    );
  }

  Widget _desktop(AppThemeTokens t) {
    return Row(
      children: [
        Container(
          width: 256,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border(right: BorderSide(color: t.cardBorder))),
          child: Column(
            children: [
              for (var i = 0; i < _sections.length; i++) ...[
                _sidebarItem(t, i),
                const SizedBox(height: 8),
              ],
              const Spacer(),
              Text('v${AppConfig.appVersion} • GitHub',
                  style: TextStyle(color: t.textSecondary, fontSize: 12)),
            ],
          ),
        ),
        Expanded(child: _tab(_selected)),
      ],
    );
  }

  Widget _sidebarItem(AppThemeTokens t, int i) {
    final active = _selected == i;
    return InkWell(
      onTap: () => setState(() => _selected = i),
      borderRadius: BorderRadius.circular(t.buttonRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: active ? t.accentPrimary.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(t.buttonRadius),
          border: Border.all(color: active ? t.accentPrimary : Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(_sections[i].icon, size: 20, color: active ? t.accentPrimary : t.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _sections[i].title,
                style: TextStyle(
                  color: active ? t.textPrimary : t.textSecondary,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobile(AppThemeTokens t) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < _sections.length; i++) ...[
          InkWell(
            onTap: () => _openMobileTab(i),
            borderRadius: BorderRadius.circular(t.cardRadius),
            child: ThemedCard(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.accentPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_sections[i].icon, color: t.accentPrimary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_sections[i].title,
                            style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(_sections[i].subtitle,
                            style: TextStyle(color: t.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: t.textSecondary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 10),
        Center(
          child: Text('v${AppConfig.appVersion} • GitHub',
              style: TextStyle(color: t.textSecondary, fontSize: 12)),
        ),
      ],
    );
  }

  void _openMobileTab(int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: widget.settings,
          builder: (context, _) => Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(title: Text(_sections[index].title)),
            body: ThemedBackground(child: SafeArea(child: _tab(index))),
          ),
        ),
      ),
    );
  }
}
