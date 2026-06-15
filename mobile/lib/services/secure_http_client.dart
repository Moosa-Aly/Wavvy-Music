import 'package:http/http.dart' as http;

class SecureHttpClient {
  // TODO: Re-enable certificate pinning if needed for production hardening.
  // Currently uses standard HTTPS (same as desktop Electron app).
  // To re-enable: add http_certificate_pinning package and configure real SHA pins.
  static Future<http.Response> get(Uri url, {Map<String, String>? headers}) async {
    return http.get(url, headers: headers);
  }
}
