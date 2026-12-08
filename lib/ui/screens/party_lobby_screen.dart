import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/party_models.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/party/party_wifi_server.dart';
import '../widgets/themed_background.dart';
import 'party_host_screen.dart';

class PartyLobbyScreen extends StatefulWidget {
  const PartyLobbyScreen({
    super.key,
    required this.config,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<PartyLobbyScreen> createState() => _PartyLobbyScreenState();
}

class _PartyLobbyScreenState extends State<PartyLobbyScreen> {
  final _server = PartyWifiServer();
  bool _starting = true;
  bool _launched = false;

  WifiPartyMode get _partyMode =>
      widget.config.isArenaMode ? WifiPartyMode.arena : WifiPartyMode.buzzers;

  @override
  void initState() {
    super.initState();
    _server.addListener(_onChanged);
    _bootServer();
  }

  Future<void> _bootServer() async {
    await _server.start(partyMode: _partyMode);
    if (mounted) setState(() => _starting = false);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _startMatch() {
    _launched = true;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => PartyHostScreen(
        config: widget.config,
        server: _server,
        settings: widget.settings,
        registry: widget.registry,
      ),
    ));
  }

  @override
  void dispose() {
    _server.removeListener(_onChanged);
    if (!_launched) _server.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final teams = _server.teams;
    final ready = teams.length >= 2;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(_partyMode.title)),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _starting
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              if (_server.startError != null)
                                ThemedCard(
                                  child: Text(
                                    _server.startError!,
                                    style: TextStyle(color: t.danger),
                                  ),
                                )
                              else
                                _qrCard(t),
                              const SizedBox(height: 12),
                              ThemedCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Подключённые команды',
                                          style: TextStyle(
                                            color: t.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${teams.length} / ${PartyPresets.maxTeams}',
                                          style: TextStyle(
                                            color: t.accentPrimary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    if (teams.isEmpty)
                                      Text(
                                        'Отсканируйте QR-код на телефонах игроков — каждый выберет имя, цвет и эмодзи.',
                                        style: TextStyle(color: t.textSecondary, fontSize: 12.5),
                                      )
                                    else
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: teams.map((tm) {
                                          return InputChip(
                                            avatar: Text(tm.emoji),
                                            label: Text(
                                              tm.name,
                                              style: TextStyle(
                                                color: tm.color,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            side: BorderSide(color: tm.color),
                                            onDeleted: () => _server.kickTeam(tm.id),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              ThemedCard(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  _partyMode == WifiPartyMode.arena
                                      ? 'Квиз-арена: все команды одновременно получают 4 варианта ответа на своих смартфонах и отвечают на скорость.'
                                      : 'Кнопки по Wi-Fi: от 2 до 6 команд соревнуются, кто первым нажмёт «ЗНАЮ!» на своём телефоне.',
                                  style: TextStyle(color: t.textSecondary, fontSize: 12, height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: (_server.isRunning && teams.isNotEmpty)
                                  ? _startMatch
                                  : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: ready ? t.success : t.accentPrimary,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                teams.isEmpty
                                    ? 'ЖДЁМ ПОДКЛЮЧЕНИЕ КОМАНД...'
                                    : 'НАЧАТЬ МАТЧ (${teams.length})',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                              ),
                            ),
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

  Widget _qrCard(AppThemeTokens t) {
    final url = _server.joinUrl;
    return ThemedCard(
      highlightBorder: true,
      child: Column(
        children: [
          if (url.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(data: url, size: 192, backgroundColor: Colors.white),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Адрес скопирован')),
                );
              },
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      url,
                      style: TextStyle(
                        color: t.accentPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.copy_rounded, size: 16, color: t.accentPrimary),
                  ],
                ),
              ),
            ),
          ] else
            Text(
              'Wi-Fi сеть не обнаружена. Подключитесь к Wi-Fi или включите точку доступа.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.warning),
            ),
          if (_server.availableIps.length > 1) ...[
            const SizedBox(height: 10),
            Text('Сетевой адаптер:', style: TextStyle(color: t.textSecondary, fontSize: 11.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: _server.availableIps.map((ip) {
                return ChoiceChip(
                  label: Text(ip, style: const TextStyle(fontSize: 11.5)),
                  selected: _server.selectedIp == ip,
                  onSelected: (_) => _server.selectIp(ip),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
