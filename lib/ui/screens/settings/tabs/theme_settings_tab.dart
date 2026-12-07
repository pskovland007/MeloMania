import 'package:flutter/material.dart';
import '../../../../core/logger/app_logger.dart';
import '../../../../core/storage/settings_store.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/app_theme_type.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../widgets/themed_background.dart';

class ThemeSettingsTab extends StatelessWidget {
  const ThemeSettingsTab({
    super.key,
    required this.settings,
    required this.themeManager,
  });

  final SettingsStore settings;
  final ThemeManager themeManager;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Выберите тему оформления',
          style: TextStyle(
            color: t.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 560;
            final cards = AppThemeType.values
                .map((type) => _ThemePreviewCard(
                      type: type,
                      selected: themeManager.currentType == type,
                      onTap: () {
                        themeManager.setTheme(type);
                        AppLogger.instance.info('THEME', 'Переключена тема: ${type.title}');
                      },
                    ))
                .toList();

            if (isWide) {
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i != cards.length - 1) const SizedBox(width: 12),
                  ],
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  cards[i],
                  if (i != cards.length - 1) const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        ThemedCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Анимации эквалайзера'),
                subtitle: Text(
                  settings.fullEqualizerAnimations
                      ? 'Полные плавные эффекты'
                      : 'Упрощённый режим для экономии ресурсов',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
                value: settings.fullEqualizerAnimations,
                onChanged: settings.setFullEqualizerAnimations,
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Крупный шрифт ответов'),
                subtitle: Text(
                  'Увеличивает названия треков и артистов на кнопках',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
                value: settings.largeAnswerFont,
                onChanged: settings.setLargeAnswerFont,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final AppThemeType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = ThemeManager.tokensFor(type);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(preview.cardRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [preview.bgPrimary, preview.bgSecondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(preview.cardRadius),
          border: Border.all(
            color: selected ? preview.accentPrimary : preview.cardBorder,
            width: selected ? 2.2 : 1.0,
          ),
          boxShadow: selected ? preview.accentShadow : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ColorDot(color: preview.accentPrimary),
                const SizedBox(width: 6),
                _ColorDot(color: preview.accentSecondary),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded,
                      color: preview.accentPrimary, size: 20),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 6,
              width: 72,
              decoration: BoxDecoration(
                gradient: preview.accentGradient,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              type.title,
              style: TextStyle(
                color: preview.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              type.subtitle,
              style: TextStyle(color: preview.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
