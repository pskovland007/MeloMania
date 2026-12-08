import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/track_model.dart';
import 'yandex_auth.dart';

class YandexStream {
  YandexStream(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  static const String _signSalt = 'XGRlBW9FXlekgbPrRHuSiA';
  final YandexAuth _auth;
  final http.Client _client;

  Future<String?> getStreamUrl(
    TrackModel track, {
    bool maxQuality = false,
  }) async {
    final logger = AppLogger.instance;
    if (!_auth.hasToken) return null;

    final infoUri = Uri.parse(
      '${YandexAuth.apiBase}/tracks/${track.id}/download-info',
    );
    logger.debug('YANDEX', 'GET $infoUri');

    try {
      final infoResp = await _client
          .get(infoUri, headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (infoResp.statusCode != 200) {
        logger.warn('YANDEX', 'download-info HTTP ${infoResp.statusCode} (${track.id})');
        return null;
      }

      final body = jsonDecode(infoResp.body) as Map<String, dynamic>;
      final options = (body['result'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (options.isEmpty) return null;

      final selected = _pickOption(options, maxQuality: maxQuality);
      final rawUrl = selected['downloadInfoUrl'] as String?;
      if (rawUrl == null || rawUrl.isEmpty) return null;

      final signedMetaUrl = rawUrl.contains('format=json')
          ? rawUrl
          : '$rawUrl${rawUrl.contains('?') ? '&' : '?'}format=json';
      final metaResp = await _client
          .get(Uri.parse(signedMetaUrl), headers: _auth.buildHeaders())
          .timeout(const Duration(seconds: 12));
      if (metaResp.statusCode != 200) return null;

      final parts = _parseDownloadMeta(metaResp.body.trim());
      if (parts == null) return null;

      final cleanPath =
          parts.path.startsWith('/') ? parts.path.substring(1) : parts.path;
      final sign = md5
          .convert(utf8.encode('$_signSalt$cleanPath${parts.s}'))
          .toString();
      final finalPath = parts.path.startsWith('/') ? parts.path : '/${parts.path}';

      return 'https://${parts.host}/get-mp3/$sign/${parts.ts}$finalPath';
    } catch (e, st) {
      logger.error('YANDEX', 'Сбой получения потока трека ${track.id}', e, st);
      return null;
    }
  }

  Map<String, dynamic> _pickOption(
    List<Map<String, dynamic>> options, {
    required bool maxQuality,
  }) {
    final mp3 = options
        .where((o) => (o['codec'] as String? ?? '').toLowerCase() == 'mp3')
        .toList();
    final pool = mp3.isNotEmpty ? mp3 : options;
    pool.sort((a, b) {
      final ba = (a['bitrateInKbps'] as num?)?.toInt() ?? 0;
      final bb = (b['bitrateInKbps'] as num?)?.toInt() ?? 0;
      return bb.compareTo(ba);
    });
    if (maxQuality) return pool.first;
    return pool.firstWhere(
      (o) => ((o['bitrateInKbps'] as num?)?.toInt() ?? 0) == 192,
      orElse: () => pool.first,
    );
  }

  _DownloadMeta? _parseDownloadMeta(String payload) {
    if (payload.startsWith('{')) {
      final json = jsonDecode(payload) as Map<String, dynamic>;
      final host = json['host']?.toString() ?? '';
      final path = json['path']?.toString() ?? '';
      final ts = json['ts']?.toString() ?? '';
      final s = json['s']?.toString() ?? '';
      if (host.isEmpty || path.isEmpty || ts.isEmpty || s.isEmpty) return null;
      return _DownloadMeta(host: host, path: path, ts: ts, s: s);
    }

    String tag(String name) =>
        RegExp('<$name>([^<]+)</$name>').firstMatch(payload)?.group(1)?.trim() ?? '';

    final host = tag('host');
    final path = tag('path');
    final ts = tag('ts');
    final s = tag('s');
    if (host.isEmpty || path.isEmpty || ts.isEmpty || s.isEmpty) return null;
    return _DownloadMeta(host: host, path: path, ts: ts, s: s);
  }
}

class _DownloadMeta {
  const _DownloadMeta({
    required this.host,
    required this.path,
    required this.ts,
    required this.s,
  });

  final String host;
  final String path;
  final String ts;
  final String s;
}
