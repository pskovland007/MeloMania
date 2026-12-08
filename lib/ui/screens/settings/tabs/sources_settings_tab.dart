import 'package:flutter/material.dart';
import '../../../../core/storage/settings_store.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/providers/music_provider.dart';
import '../../../../data/providers/provider_registry.dart';
import '../../../widgets/provider_token_card.dart';
import '../../../widgets/qobuz_login_dialog.dart';
import '../../../widgets/themed_background.dart';

class SourcesSettingsTab extends StatefulWidget {
  const SourcesSettingsTab({
    super.key,
    required this.settings,
    required this.registry,
  });

  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<SourcesSettingsTab> createState() => _SourcesSettingsTabState();
}

class _SourcesSettingsTabState extends State<SourcesSettingsTab> {
  late final TextEditingController _yandexCtrl;
  late final TextEditingController _qobuzCtrl;
  bool _checkingYandex = false;
  bool _checkingQobuz = false;
  AuthCheckResult? _yandexResult;
  AuthCheckResult? _qobuzResult;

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

  Future<void> _verifyYandex() async {
    await widget.settings.setYandexToken(_yandexCtrl.text);
    setState(() => _checkingYandex = true);
    final res = await widget.registry.yandex.verifyAuth();
    if (!mounted) return;
    setState(() {
      _checkingYandex = false;
      _yandexResult = res;
    });
  }

  Future<void> _verifyQobuz() async {
    await widget.settings.setQobuzToken(_qobuzCtrl.text);
    setState(() => _checkingQobuz = true);
    final res = await widget.registry.qobuz.verifyAuth();
    if (!mounted) return;
    setState(() {
      _checkingQobuz = false;
      _qobuzResult = res;
    });
  }

  Future<void> _loginQobuzByPassword() async {
    final res = await QobuzLoginDialog.show(context, widget.registry.qobuz);
    if (!mounted || res == null) return;
    _qobuzCtrl.text = widget.settings.qobuzToken;
    setState(() => _qobuzResult = res);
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
              Text('Активный источник музыки',
                  style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              SegmentedButton<MusicSourceMode>(
                segments: const [
                  ButtonSegment(value: MusicSourceMode.yandex, label: Text('Яндекс')),
                  ButtonSegment(value: MusicSourceMode.qobuz, label: Text('Qobuz')),
                  ButtonSegment(value: MusicSourceMode.both, label: Text('Оба вместе')),
                ],
                selected: {s.sourceMode},
                onSelectionChanged: (sel) => s.setSourceMode(sel.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ProviderTokenCard(
          title: 'Яндекс Музыка (OAuth-токен)',
          hintText: 'y0_AgAAAAA...',
          controller: _yandexCtrl,
          checking: _checkingYandex,
          result: _yandexResult,
          onChanged: s.setYandexToken,
          onVerify: _verifyYandex,
        ),
        const SizedBox(height: 14),
        ProviderTokenCard(
          title: 'Qobuz (user_auth_token или вход)',
          hintText: 'Введите user_auth_token Qobuz',
          controller: _qobuzCtrl,
          checking: _checkingQobuz,
          result: _qobuzResult,
          onChanged: s.setQobuzToken,
          onVerify: _verifyQobuz,
          extraAction: OutlinedButton.icon(
            onPressed: _checkingQobuz ? null : _loginQobuzByPassword,
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Войти по логину'),
          ),
        ),
        const SizedBox(height: 14),
        ThemedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Качество аудиопотока',
                  style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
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
