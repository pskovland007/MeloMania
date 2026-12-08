import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/logger/app_logger.dart';
import '../../data/models/duel_state.dart';
import 'wifi_buzzer_html.dart';

class _BuzzerClient {
  _BuzzerClient(this.socket);
  final WebSocket socket;
  DuelPlayerId? team;
}

class WifiBuzzerServer extends ChangeNotifier {
  static const int preferredPort = 8765;

  HttpServer? _httpServer;
  final List<_BuzzerClient> _clients = [];
  List<String> availableIps = const [];
  String? selectedIp;
  int port = preferredPort;
  String? startError;
  Map<String, dynamic> _lastState = const {};

  void Function(DuelPlayerId player)? onBuzz;
  void Function(DuelPlayerId player, int optionIndex)? onAnswer;

  bool get isRunning => _httpServer != null;
  int get p1ClientsCount => _clients.where((c) => c.team == DuelPlayerId.p1).length;
  int get p2ClientsCount => _clients.where((c) => c.team == DuelPlayerId.p2).length;
  bool get p1Connected => p1ClientsCount > 0;
  bool get p2Connected => p2ClientsCount > 0;
  String get joinUrl =>
      selectedIp == null ? '' : 'http://$selectedIp:$port';

  Future<bool> start({
    required String p1Name,
    required String p2Name,
  }) async {
    if (_httpServer != null) return true;
    startError = null;
    availableIps = await _detectLanIps();
    selectedIp = availableIps.isNotEmpty ? availableIps.first : null;

    try {
      _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort);
      port = _httpServer!.port;
    } catch (_) {
      try {
        _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, 0);
        port = _httpServer!.port;
      } catch (e, st) {
        startError = 'Не удалось запустить локальный сервер: $e';
        AppLogger.instance.error('WIFI', 'Сбой старта HTTP-сервера', e, st);
        notifyListeners();
        return false;
      }
    }

    _lastState = {
      'type': 'state',
      'phase': 'lobby',
      'p1Name': p1Name,
      'p2Name': p2Name,
      'p1Score': 0,
      'p2Score': 0,
      'p1Connected': false,
      'p2Connected': false,
    };

    _httpServer!.listen(_handleRequest);
    AppLogger.instance.info('WIFI', 'Сервер кнопок запущен: $joinUrl');
    notifyListeners();
    return true;
  }

  void selectIp(String ip) {
    if (availableIps.contains(ip)) {
      selectedIp = ip;
      notifyListeners();
    }
  }

  void broadcastState(Map<String, dynamic> payload) {
    final full = <String, dynamic>{
      'type': 'state',
      ...payload,
      'p1Connected': p1Connected,
      'p2Connected': p2Connected,
    };
    _lastState = full;
    final encoded = jsonEncode(full);
    for (final c in List<_BuzzerClient>.from(_clients)) {
      try {
        c.socket.add(encoded);
      } catch (_) {}
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(request)) {
      try {
        final ws = await WebSocketTransformer.upgrade(request);
        _attachClient(ws);
      } catch (e) {
        AppLogger.instance.warn('WIFI', 'Сбой WebSocket upgrade: $e');
      }
      return;
    }

    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType('text', 'html', charset: 'utf-8')
      ..write(wifiBuzzerHtmlPage);
    await request.response.close();
  }

  void _attachClient(WebSocket ws) {
    final client = _BuzzerClient(ws);
    _clients.add(client);
    try {
      ws.add(jsonEncode({
        ..._lastState,
        'p1Connected': p1Connected,
        'p2Connected': p2Connected,
      }));
    } catch (_) {}

    ws.listen(
      (raw) => _onMessage(client, raw),
      onDone: () => _detachClient(client),
      onError: (_) => _detachClient(client),
    );
  }

  void _onMessage(_BuzzerClient client, dynamic raw) {
    if (raw is! String) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      final teamStr = map['team'] as String?;
      final team = teamStr == 'p1'
          ? DuelPlayerId.p1
          : (teamStr == 'p2' ? DuelPlayerId.p2 : null);

      if (type == 'join' && team != null) {
        client.team = team;
        notifyListeners();
        broadcastState(_lastState);
      } else if (type == 'leave') {
        client.team = null;
        notifyListeners();
        broadcastState(_lastState);
      } else if (type == 'buzz') {
        final target = team ?? client.team;
        if (target != null) onBuzz?.call(target);
      } else if (type == 'answer') {
        final target = team ?? client.team;
        final idx = (map['index'] as num?)?.toInt();
        if (target != null && idx != null) onAnswer?.call(target, idx);
      }
    } catch (_) {}
  }

  void _detachClient(_BuzzerClient client) {
    _clients.remove(client);
    notifyListeners();
    if (_httpServer != null) broadcastState(_lastState);
  }

  Future<List<String>> _detectLanIps() async {
    final preferred = <String>[];
    final others = <String>[];
    try {
      final ifaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in ifaces) {
        final name = iface.name.toLowerCase();
        final isVirtual = name.contains('virtual') ||
            name.contains('vmware') ||
            name.contains('vbox') ||
            name.contains('vethernet') ||
            name.contains('docker') ||
            name.contains('tun');
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('169.254.') || ip.startsWith('127.')) continue;
          final isLan = ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              ip.startsWith('172.');
          if (isLan && !isVirtual) {
            preferred.add(ip);
          } else {
            others.add(ip);
          }
        }
      }
    } catch (e) {
      AppLogger.instance.warn('WIFI', 'Ошибка поиска IP-адресов: $e');
    }
    return [...preferred, ...others];
  }

  Future<void> stop() async {
    onBuzz = null;
    onAnswer = null;
    for (final c in List<_BuzzerClient>.from(_clients)) {
      try {
        await c.socket.close();
      } catch (_) {}
    }
    _clients.clear();
    final srv = _httpServer;
    _httpServer = null;
    if (srv != null) {
      await srv.close(force: true);
      AppLogger.instance.info('WIFI', 'Сервер кнопок остановлен');
    }
    notifyListeners();
  }
}
