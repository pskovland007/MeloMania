import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../../../core/logger/app_logger.dart';
import '../../models/track_model.dart';
import 'qobuz_auth.dart';

class QobuzStream {
  QobuzStream(this._auth, {http.Client? client})
      : _client = client ?? http.Client();

  final QobuzAuth _auth;
  final http.Client _client;

  Future<String?> getStreamUrl(
    TrackModel track, {
    bool maxQuality = false,
  }) async {
    if (!_auth.hasToken || !await _auth.ensureAppCredentials()) return null;

    final formats = maxQuality ? const [6, 5] : const [5];
    for (final formatId in formats) {
      final url = await _tryWithSecrets(track.id, formatId);
      if (url != null) return url;
    }
    if (await _auth.ensureAppCredentials(forceRefresh: true)) {
      for (final formatId in formats) {
        final url = await _tryWithSecrets(track.id, formatId);
        if (url != null) return url;
      }
    }
    return null;
  }

  Future<String?> _tryWithSecrets(String trackId, int formatId) async {
    final logger = AppLogger.instance;
    for (final secret in _auth.candidateSecrets) {
      final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final sigRaw =
          'trackgetFileUrlformat_id${formatId}intentstreamtrack_id$trackId$ts$secret';
      final sig = md5.convert(utf8.encode(sigRaw)).toString();
      final uri = Uri.parse('${QobuzAuth.apiBase}/track/getFileUrl').replace(
        queryParameters: {
          'track_id': trackId,
          'format_id': '$formatId',
          'intent': 'stream',
          'request_ts': '$ts',
          'request_sig': sig,
        },
      );

      try {
        logger.debug('QOBUZ', 'GET /track/getFileUrl (id=$trackId, fmt=$formatId)');
        final resp = await _client
            .get(uri, headers: _auth.buildHeaders())
            .timeout(const Duration(seconds: 12));

        if (resp.statusCode == 200) {
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final url = (json['url'] as String? ?? '').trim();
          if (url.isNotEmpty) {
            await _auth.rememberWorkingSecret(secret);
            return url;
          }
        } else if (resp.statusCode != 400) {
          logger.warn('QOBUZ', 'getFileUrl HTTP ${resp.statusCode} для трека $trackId');
          return null;
        }
      } catch (e, st) {
        logger.error('QOBUZ', 'Ошибка получения потока Qobuz ($trackId)', e, st);
        return null;
      }
    }
    return null;
  }
}
