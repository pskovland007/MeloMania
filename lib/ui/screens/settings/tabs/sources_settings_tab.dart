import 'package:flutter/material.dart';
import '../../../../core/logger/app_logger.dart';
import '../../../../core/storage/settings_store.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../widgets/themed_background.dart';

class SourcesSettingsTab extends StatefulWidget {
  const SourcesSettingsTab({super.key, required this.settings});

  final SettingsStore settings;

  @override
  State<SourcesSettingsTab> createState() => _SourcesSettingsTabState();
}

class _SourcesSettingsTabState extends State<SourcesSettingsTab> {
  late final TextEditingController _yandexCtrl;
  late final TextEditingController _qobuzCtrl;
  bool _hideYandex = true;
  bool _hideQobuz = true;
  String _yandexStatus = 'Не проверен';
  String _qobuzStatus = 'Не проверен';

  @override
  void initState() {
    super.initState();
    _yandexCtrl = TextEditingController(text: widget.settings.yandexToken);
    _qobuzCtrl = TextEditingController(text: widget.settings.qobuzToken);
  }

  @override
  void dispose() {
    _yandexCtrl.dispose();
    _qobuzCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndVerifyYandex() async {
    final token = _yandexCtrl.text.trim();
    await widget.settings.setYandexToken(token);
    if (token.isEmpty) {
      setState(() => _yandexStatus = 'Токен пустой');
      return;
    }
    AppLogger.instance.info('SOURCES', 'Сохранён токен Яндекс Музыки: token=$token');
    setState(() {
      _yandexStatus = 'Сохранён локально (сетевая проверка подключится на Этапе 2)';
    });
  }

  Future<void> _saveAndVerifyQobuz() async {
    final token = _qobuzCtrl.text.trim();
    await widget.settings.setQobuzToken(token);
    if (token.isEmpty) {
      setState(() => _qobuzStatus = 'Токен пустой');
      return;
    }
    AppLogger.instance.info('SOURCES', 'Сохранён токен Qobuz: user_auth_token=$token');
    setState(() {
      _qobuzStatus = 'Сохранён локально (сетевая проверка подключится на Этапе 2)';
    });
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
              Text(
                'Активный источник музыки',
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<MusicSourceMode>(
                segments: const [
                  ButtonSegment(
                    value: MusicSourceMode.yandex,
                    label: Text('Яндекс'),
                  ),
                  ButtonSegment(
                    value: MusicSourceMode.qobuz,
                    label: Text('Qobuz'),
                  ),
                  ButtonSegment(
                    value: MusicSourceMode.both,
                    label: Text('Оба вместе'),
                  ),
                ],
                selected: {s.sourceMode},
                onSelectionChanged: (sel) => s.setSourceMode(sel.first),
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
                'Яндекс Музыка (OAuth-токен)',
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _yandexCtrl,
                obscureText: _hideYandex,
                decoration: InputDecoration(
                  hintText: 'y0_AgAAAAA...',
                  suffixIcon: IconButton(
                    icon: Icon(_hideYandex ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _hideYandex = !_hideYandex),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: _saveAndVerifyYandex,
                    child: const Text('Проверить'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _yandexStatus,
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ),
                ],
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
                'Qobuz (user_auth_token)',
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _qobuzCtrl,
                obscureText: _hideQobuz,
                decoration: InputDecoration(
                  hintText: 'Введите user_auth_token Qobuz',
                  suffixIcon: IconButton(
                    icon: Icon(_hideQobuz ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _hideQobuz = !_hideQobuz),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: _saveAndVerifyQobuz,
                    child: const Text('Проверить'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _qobuzStatus,
                      style: TextStyle(color: t.textSecondary, fontSize: 12),
                    ),
                  ),
                ],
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
                'Качество аудиопотока',
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SegmentedButton<AudioQualityMode>(
                segments: const [
                  ButtonSegment(
                    value: AudioQualityMode.fastMp3,
                    label: Text('Быстрый старт MP3'),
                  ),
                  ButtonSegment(
                    value: AudioQualityMode.maximum,
                    label: Text('Максимальное'),
                  ),
                ],
                selected: {s.audioQuality},
                onSelectionChanged: (sel) => s.setAudioQuality(sel.first),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
