import 'package:flutter/material.dart';
import '../../../../core/storage/settings_store.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../game/engine/session_history.dart';
import '../../../widgets/key_capture_dialog.dart';
import '../../../widgets/themed_background.dart';

class GameplaySettingsTab extends StatelessWidget {
  const GameplaySettingsTab({super.key, required this.settings});

  final SettingsStore settings;

  Future<void> _captureKey(BuildContext context, bool isPlayer1) async {
    final chosen = await KeyCaptureDialog.show(
      context,
      isPlayer1 ? 'Игрок 1' : 'Игрок 2',
    );
    if (chosen == null || chosen.isEmpty) return;
    if (isPlayer1) {
      await settings.setDuelPlayerKeys(chosen, settings.duelPlayer2Key);
    } else {
      await settings.setDuelPlayerKeys(settings.duelPlayer1Key, chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final s = settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Треков в раунде по умолчанию',
                  style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [5, 10, 15, 20, 30, 0].map((count) {
                  return ChoiceChip(
                    label: Text(count == 0 ? '∞' : '$count'),
                    selected: s.tracksPerRound == count,
                    onSelected: (_) => s.setTracksPerRound(count),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Пропуск тишины в начале'),
                subtitle: Text(
                  'Отсекает пустые миллисекунды на старте трека',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
                value: s.skipIntroSilence,
                onChanged: s.setSkipIntroSilence,
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Обложки в вариантах ответа'),
                subtitle: Text(
                  'Показывать мини-обложку альбома на каждой из 4 кнопок',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
                value: s.showOptionCovers,
                onChanged: s.setShowOptionCovers,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: SessionHistory.instance,
          builder: (context, _) => ThemedCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Антиповтор сессии',
                          style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        'Сыграно уникальных песен: ${SessionHistory.instance.count}',
                        style: TextStyle(color: t.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: SessionHistory.instance.count == 0
                      ? null
                      : () {
                          SessionHistory.instance.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('История сессии сброшена')),
                          );
                        },
                  child: const Text('Сбросить'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Громкость',
                  style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _VolumeRow(label: 'Музыка', value: s.musicVolume, onChanged: s.setMusicVolume),
              _VolumeRow(label: 'Звуковые эффекты', value: s.sfxVolume, onChanged: s.setSfxVolume),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Дуэль (MeloDuel)',
                  style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(child: Text('Время на ответ')),
                  Text('${s.duelAnswerSeconds} сек',
                      style: TextStyle(color: t.accentPrimary, fontWeight: FontWeight.w700)),
                ],
              ),
              Slider(
                value: s.duelAnswerSeconds.toDouble(),
                min: 4,
                max: 10,
                divisions: 6,
                onChanged: (v) => s.setDuelAnswerSeconds(v.round()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Штраф за ошибку'),
                value: s.duelErrorPenalty,
                onChanged: s.setDuelErrorPenalty,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Переворот верхней половины (Android)'),
                value: s.duelFlipTopAndroid,
                onChanged: s.setDuelFlipTopAndroid,
              ),
              const Divider(height: 16),
              Text('Клавиши на Windows', style: TextStyle(color: t.textSecondary, fontSize: 12)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _captureKey(context, true),
                      icon: const Icon(Icons.keyboard_rounded, size: 18),
                      label: Text('Игрок 1: ${s.duelPlayer1Key}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _captureKey(context, false),
                      icon: const Icon(Icons.keyboard_rounded, size: 18),
                      label: Text('Игрок 2: ${s.duelPlayer2Key}'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({required this.label, required this.value, required this.onChanged});

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('${(value * 100).round()}%', style: TextStyle(color: t.textSecondary, fontSize: 12)),
          ],
        ),
        Slider(value: value, onChanged: onChanged),
      ],
    );
  }
}
