import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import 'themed_background.dart';

class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key, required this.onOpenSources});

  final VoidCallback onOpenSources;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: ThemedCard(
          highlightBorder: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.library_music_rounded, color: t.accentPrimary, size: 42),
              const SizedBox(height: 12),
              Text(
                'Подключите источник музыки',
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Укажите OAuth-токен Яндекс Музыки или войдите в Qobuz в настройках, '
                'чтобы загрузить подборки и плейлисты.',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onOpenSources,
                style: FilledButton.styleFrom(
                  backgroundColor: t.accentPrimary,
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.key_rounded),
                label: const Text('Настроить источники'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
