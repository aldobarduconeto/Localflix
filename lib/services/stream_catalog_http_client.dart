import 'package:http/http.dart' as http;

/// Shared request policy for public channel and VOD catalog feeds.
class StreamCatalogHttpClient {
  StreamCatalogHttpClient._();

  static const Duration defaultTimeout = Duration(seconds: 8);
  static const String _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  static Future<http.Response> get(
    http.Client client,
    Uri uri, {
    String accept = '*/*',
    Duration timeout = defaultTimeout,
  }) {
    return client
        .get(
          uri,
          headers: {
            'User-Agent': _userAgent,
            'Accept': accept,
          },
        )
        .timeout(timeout);
  }
}
