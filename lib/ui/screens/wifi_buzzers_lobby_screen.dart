import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/storage/settings_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/providers/provider_registry.dart';
import '../../game/wifi/wifi_buzzer_server.dart';
import '../widgets/themed_background.dart';
import 'wifi_duel_host_screen.dart';

class WifiBuzzersLobbyScreen extends StatefulWidget {
  const WifiBuzzersLobbyScreen({
    super.key,
    required this.config,
    required this.settings,
    required this.registry,
  });

  final DuelConfig config;
  final SettingsStore settings;
  final ProviderRegistry registry;

  @override
  State<WifiBuzzersLobbyScreen> createState() => _WifiBuzzersLobbyScreenState();
}

class _WifiBuzzersLobbyScreenState extends State<WifiBuzzersLobbyScreen> {
  final _server = WifiBuzzerServer();
  bool _starting = true;
  bool _launchedGame = false;

  @override
  void initState() {
    super.initState();
    _server.addListener(_onChanged);
    _bootServer();
  }

  Future<void> _bootServer() async {
    await _server.start(
      p1Name: widget.config.player1Name,
      p2Name: widget.config.player2Name,
    );
    if (mounted) setState(() => _starting = false);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _startMatch() {
    _launchedGame = true;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => WifiDuelHostScreen(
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
    if (!_launchedGame) {
      _server.stop();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final bothReady = _server.p1Connected && _server.p2Connected;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Кнопки по Wi-Fi')),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: _teamChip(
                                      t,
                                      name: widget.config.player1Name,
                                      color: const Color(0xFFFF5E73),
                                      connected: _server.p1Connected,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _teamChip(
                                      t,
                                      name: widget.config.player2Name,
                                      color: const Color(0xFF38BDF8),
                                      connected: _server.p2Connected,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ThemedCard(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  'Наведите камеру других смартфонов на QR-код — кнопка откроется прямо в браузере (подходит Android и iPhone). '
                                  'Если нет роутера, включите точку доступа на этом телефоне и подключите к ней остальные.',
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
                              onPressed: _server.isRunning ? _startMatch : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: bothReady ? t.success : t.accentPrimary,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                bothReady ? 'ОБЕ КНОПКИ ГОТОВЫ — СТАРТ!' : 'НАЧАТЬ МАТЧ',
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
              child: QrImageView(
                data: url,
                size: 196,
                backgroundColor: Colors.white,
              ),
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
            Text('Выберите сеть, если на ПК несколько адаптеров:',
                style: TextStyle(color: t.textSecondary, fontSize: 11.5)),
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

  Widget _teamChip(
    AppThemeTokens t, {
    required String name,
    required Color color,
    required bool connected,
  }) {
    return ThemedCard(
      highlightBorder: connected,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            connected ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
            color: connected ? t.success : color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13.5)),
                Text(
                  connected ? 'Телефон подключён' : 'Ожидание...',
                  style: TextStyle(color: t.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
