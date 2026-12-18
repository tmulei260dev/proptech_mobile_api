import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/middleware/error_middleware.dart';
import 'package:proptech_mobile_api/middleware/security_headers_middleware.dart';
import 'package:proptech_mobile_api/utils/json_response.dart';

void main() {
  Request createRequest(String path) {
    return Request('GET', Uri.parse('http://localhost$path'));
  }

  void expectSecurityHeaders(Response response) {
    expect(response.headers['x-content-type-options'], 'nosniff');

    expect(response.headers['x-frame-options'], 'DENY');

    expect(response.headers['x-xss-protection'], '0');

    expect(response.headers['referrer-policy'], 'no-referrer');

    expect(response.headers['cache-control'], 'no-store');

    expect(response.headers.containsKey('x-powered-by'), isFalse);
  }

  group('Security headers middleware', () {
    test('Health response includes security headers', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/health'));

      expect(response.statusCode, 200);
      expectSecurityHeaders(response);
    });

    test('Root response includes security headers', () async {
      final app = createApp();

      final response = await app(createRequest('/'));

      expect(response.statusCode, 200);
      expectSecurityHeaders(response);
      expect(await response.readAsString(), 'Hello, World!\n');
    });

    test('Unknown route includes security headers', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/nonexistent'));

      expect(response.statusCode, 404);
      expectSecurityHeaders(response);

      final body = jsonDecode(await response.readAsString());

      expect(body['error'], 'route_not_found');
    });

    test('Validation error includes security headers', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/listings/abc'));

      expect(response.statusCode, 400);
      expectSecurityHeaders(response);

      final body = jsonDecode(await response.readAsString());

      expect(body['error'], 'invalid_listing_id');
    });

    test('Readiness failure includes security headers', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/ready'));

      expect(response.statusCode, 503);
      expectSecurityHeaders(response);
    });

    test('Internal error includes security headers', () async {
      final handler = Pipeline()
          .addMiddleware(securityHeadersMiddleware())
          .addMiddleware(errorMiddleware())
          .addHandler(
            (request) => throw StateError('Synthetic internal failure'),
          );

      final response = await handler(createRequest('/api/v1/test'));

      expect(response.statusCode, 500);
      expectSecurityHeaders(response);

      final body = jsonDecode(await response.readAsString());

      expect(body['error'], 'internal_server_error');
    });

    test('Existing insecure headers are overridden', () async {
      final handler = securityHeadersMiddleware()(
        (request) => Response.ok(
          'Test response',
          headers: {
            'x-frame-options': 'SAMEORIGIN',
            'x-xss-protection': '1; mode=block',
            'cache-control': 'public, max-age=3600',
            'referrer-policy': 'unsafe-url',
          },
        ),
      );

      final response = await handler(createRequest('/test'));

      expectSecurityHeaders(response);
    });

    test('Existing framework disclosure is removed', () async {
      final handler = securityHeadersMiddleware()(
        (request) => Response.ok(
          'Test response',
          headers: {'x-powered-by': 'Synthetic framework'},
        ),
      );

      final response = await handler(createRequest('/test'));

      expectSecurityHeaders(response);
    });

    test('JSON content type and response body are preserved', () async {
      final handler = securityHeadersMiddleware()(
        (request) => jsonResponse({'status': 'ok', 'total_records': 120}),
      );

      final response = await handler(createRequest('/api/v1/test'));

      expect(response.statusCode, 200);
      expectSecurityHeaders(response);

      expect(response.headers['content-type'], contains('application/json'));

      final body = jsonDecode(await response.readAsString());

      expect(body['status'], 'ok');
      expect(body['total_records'], 120);
    });

    test('Production-only headers are not introduced', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/health'));

      expect(
        response.headers.containsKey('strict-transport-security'),
        isFalse,
      );

      expect(
        response.headers.containsKey('access-control-allow-origin'),
        isFalse,
      );
    });
  });
}
