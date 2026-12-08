import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/logger/app_logger.dart';
import '../../data/models/party_models.dart';
import 'party_wifi_html.dart';

class _PartySocket {
  _PartySocket(this.socket);
  final WebSocket socket;
  String? teamId;
}

class PartyWifiServer extends ChangeNotifier {
  static const int preferredPort = 8765;

  HttpServer? _httpServer;
  final List<_PartySocket> _sockets = [];
  final List<PartyTeam> _teams = [];

  WifiPartyMode mode = WifiPartyMode.buzzers;
  List<String> availableIps = const [];
  String? selectedIp;
  int port = preferredPort;
  String? startError;
  Map<String, dynamic> _lastState = const {};

  void Function(String teamId)? onBuzz;
  void Function(String teamId, int optionIndex)? onAnswer;

  bool get isRunning => _httpServer != null;
  List<PartyTeam> get teams => List.unmodifiable(_teams);
  int get connectedCount => _teams.where((t) => t.connected).length;
  String get joinUrl => selectedIp == null ? '' : 'http://$selectedIp:$port';

  PartyTeam? findTeam(String id) {
    for (final t in _teams) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<bool> start({required WifiPartyMode partyMode}) async {
    mode = partyMode;
    if (_httpServer != null) {
      broadcastState(_lastState);
      return true;
    }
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
        AppLogger.instance.error('PARTY', 'Сбой старта Wi-Fi сервера', e, st);
        notifyListeners();
        return false;
      }
    }

    _lastState = {
      'type': 'state',
      'mode': mode.name,
      'phase': 'lobby',
    };

    _httpServer!.listen(_handleRequest);
    AppLogger.instance.info('PARTY', 'Party Wi-Fi сервер (${mode.name}): $joinUrl');
    notifyListeners();
    return true;
  }

  void selectIp(String ip) {
    if (availableIps.contains(ip)) {
      selectedIp = ip;
      notifyListeners();
    }
  }

  void kickTeam(String teamId) {
    for (final s in List<_PartySocket>.from(_sockets)) {
      if (s.teamId == teamId) {
        try {
          s.socket.add(jsonEncode({'type': 'kicked'}));
        } catch (_) {}
        s.teamId = null;
      }
    }
    _teams.removeWhere((t) => t.id == teamId);
    notifyListeners();
    broadcastState(_lastState);
  }

  void resetAllTeamsForRematch() {
    for (final t in _teams) {
      t.resetMatchStats();
    }
    notifyListeners();
  }

  void broadcastState(Map<String, dynamic> payload) {
    final full = <String, dynamic>{
      'type': 'state',
      ...payload,
      'mode': mode.name,
      'teams': _teams.map((t) => t.toClientJson()).toList(),
    };
    _lastState = full;
    final encoded = jsonEncode(full);
    for (final s in List<_PartySocket>.from(_sockets)) {
      try {
        s.socket.add(encoded);
      } catch (_) {}
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(request)) {
      try {
        final ws = await WebSocketTransformer.upgrade(request);
        _attachSocket(ws);
      } catch (e) {
        AppLogger.instance.warn('PARTY', 'Сбой WebSocket upgrade: $e');
      }
      return;
    }

    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType('text', 'html', charset: 'utf-8')
      ..write(partyWifiHtmlPage);
    await request.response.close();
  }

  void _attachSocket(WebSocket ws) {
    final sock = _PartySocket(ws);
    _sockets.add(sock);
    try {
      ws.add(jsonEncode({
        ..._lastState,
        'mode': mode.name,
        'teams': _teams.map((t) => t.toClientJson()).toList(),
      }));
    } catch (_) {}

    ws.listen(
      (raw) => _onMessage(sock, raw),
      onDone: () => _detachSocket(sock),
      onError: (_) => _detachSocket(sock),
    );
  }

  void _onMessage(_PartySocket sock, dynamic raw) {
    if (raw is! String) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      final id = (map['id'] as String? ?? sock.teamId ?? '').trim();

      if (type == 'join' && id.isNotEmpty) {
        final name = (map['name'] as String? ?? 'Команда').trim();
        final color = (map['color'] as String? ?? PartyPresets.colors.first).trim();
        final emoji = (map['emoji'] as String? ?? PartyPresets.emojis.first).trim();
        final existing = findTeam(id);

        if (existing != null) {
          existing
            ..name = name.isEmpty ? existing.name : name
            ..colorHex = color
            ..emoji = emoji
            ..connected = true;
          sock.teamId = id;
        } else {
          if (_teams.length >= PartyPresets.maxTeams) {
            sock.socket.add(jsonEncode({
              'type': 'error',
              'message': 'Достигнут лимит команд (${PartyPresets.maxTeams})',
            }));
            return;
          }
          _teams.add(PartyTeam(
            id: id,
            name: name.isEmpty ? 'Команда ${_teams.length + 1}' : name,
            emoji: emoji,
            colorHex: color,
            connected: true,
          ));
          sock.teamId = id;
        }
        notifyListeners();
        broadcastState(_lastState);
      } else if (type == 'leave' && id.isNotEmpty) {
        sock.teamId = null;
        if (_lastState['phase'] == 'lobby') {
          _teams.removeWhere((t) => t.id == id);
        } else {
          final team = findTeam(id);
          if (team != null) team.connected = false;
        }
        notifyListeners();
        broadcastState(_lastState);
      } else if (type == 'buzz' && id.isNotEmpty) {
        onBuzz?.call(id);
      } else if (type == 'answer' && id.isNotEmpty) {
        final idx = (map['index'] as num?)?.toInt();
        if (idx != null) onAnswer?.call(id, idx);
      }
    } catch (_) {}
  }

  void _detachSocket(_PartySocket sock) {
    _sockets.remove(sock);
    final tid = sock.teamId;
    if (tid != null) {
      final stillOnline = _sockets.any((s) => s.teamId == tid);
      if (!stillOnline) {
        final team = findTeam(tid);
        if (team != null) team.connected = false;
      }
    }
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
      AppLogger.instance.warn('PARTY', 'Ошибка поиска IP-адресов: $e');
    }
    return [...preferred, ...others];
  }

  Future<void> stop() async {
    onBuzz = null;
    onAnswer = null;
    for (final s in List<_PartySocket>.from(_sockets)) {
      try {
        await s.socket.close();
      } catch (_) {}
    }
    _sockets.clear();
    _teams.clear();
    final srv = _httpServer;
    _httpServer = null;
    if (srv != null) {
      await srv.close(force: true);
      AppLogger.instance.info('PARTY', 'Party Wi-Fi сервер остановлен');
    }
    notifyListeners();
  }
}
