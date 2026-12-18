import 'package:shelf/shelf.dart';

Middleware securityHeadersMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final response = await innerHandler(request);

      return response.change(
        headers: {
          'x-content-type-options': 'nosniff',
          'x-frame-options': 'DENY',
          'x-xss-protection': '0',
          'referrer-policy': 'no-referrer',
          'cache-control': 'no-store',
          'x-powered-by': null,
        },
      );
    };
  };
}
