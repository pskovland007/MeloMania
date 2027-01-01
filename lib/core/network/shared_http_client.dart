import 'package:http/http.dart' as http;

/// Единый переиспользуемый HTTP-клиент с общим пулом keep-alive соединений.
class SharedHttpClient {
  SharedHttpClient._();

  static http.Client? _client;

  static http.Client get instance => _client ??= http.Client();

  static void close() {
    _client?.close();
    _client = null;
  }
}
