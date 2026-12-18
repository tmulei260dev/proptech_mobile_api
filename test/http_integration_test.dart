import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/middleware/error_middleware.dart';
import 'package:proptech_mobile_api/middleware/security_headers_middleware.dart';
import 'package:proptech_mobile_api/server/http_server.dart';

void main() {
  late HttpServer server;
  late http.Client client;
  late String baseUrl;

  Future<http.Response> get(String path) {
    return client
        .get(Uri.parse('$baseUrl$path'))
        .timeout(const Duration(seconds: 10));
  }

  void expectSecurityHeaders(http.Response response) {
    expect(response.headers['x-content-type-options'], 'nosniff');

    expect(response.headers['x-frame-options'], 'DENY');

    expect(response.headers['x-xss-protection'], '0');

    expect(response.headers['referrer-policy'], 'no-referrer');

    expect(response.headers['cache-control'], 'no-store');

    expect(response.headers.containsKey('x-powered-by'), isFalse);
  }

  void expectJsonContentType(http.Response response) {
    expect(response.headers['content-type'], contains('application/json'));
  }

  group('HTTP transport integration', () {
    setUp(() async {
      server = await startHttpServer(
        createApp(),
        InternetAddress.loopbackIPv4,
        0,
      );

      baseUrl = 'http://127.0.0.1:${server.port}';

      client = http.Client();
    });

    tearDown(() async {
      client.close();

      await server.close(force: true);
    });

    test('Health endpoint returns HTTP 200 over TCP', () async {
      final response = await get('/api/v1/health');

      expect(response.statusCode, 200);

      expectJsonContentType(response);

      final body = jsonDecode(response.body);

      expect(body['status'], 'ok');
      expect(body['service'], 'proptech-mobile-api');
      expect(body['api_version'], 'v1');
    });

    test('Health response has all security headers', () async {
      final response = await get('/api/v1/health');

      expectSecurityHeaders(response);
    });

    test('Framework disclosure is absent over HTTP', () async {
      final response = await get('/api/v1/health');

      expect(response.headers.containsKey('x-powered-by'), isFalse);

      expect(response.headers.containsKey('server'), isFalse);
    });

    test('Root endpoint preserves its plain-text body', () async {
      final response = await get('/');

      expect(response.statusCode, 200);
      expect(response.body, 'Hello, World!\n');

      expectSecurityHeaders(response);
    });

    test('Echo endpoint remains functional', () async {
      final response = await get('/echo/hello');

      expect(response.statusCode, 200);
      expect(response.body, 'hello\n');

      expectSecurityHeaders(response);
    });

    test('Unknown API route returns JSON 404', () async {
      final response = await get('/api/v1/nonexistent');

      expect(response.statusCode, 404);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['error'], 'route_not_found');

      expect(body['message'], 'The requested API endpoint was not found.');
    });

    test('Unknown non-API route returns JSON 404', () async {
      final response = await get('/nonexistent');

      expect(response.statusCode, 404);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['error'], 'route_not_found');
    });

    test('Invalid listing ID returns JSON 400', () async {
      final response = await get('/api/v1/listings/abc');

      expect(response.statusCode, 400);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['error'], 'invalid_listing_id');
    });

    test('Invalid pagination returns JSON 400', () async {
      final response = await get('/api/v1/listings?page=0');

      expect(response.statusCode, 400);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['error'], 'invalid_parameters');
    });

    test('Readiness returns JSON 503 without database', () async {
      final response = await get('/api/v1/ready');

      expect(response.statusCode, 503);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['status'], 'unavailable');
      expect(body['database'], 'unavailable');
    });

    test('Development HTTP does not introduce HSTS', () async {
      final response = await get('/api/v1/health');

      expect(
        response.headers.containsKey('strict-transport-security'),
        isFalse,
      );
    });

    test('Permissive CORS is not introduced', () async {
      final response = await get('/api/v1/health');

      expect(
        response.headers.containsKey('access-control-allow-origin'),
        isFalse,
      );
    });
  });

  group('HTTP internal error integration', () {
    test('Synthetic server failure returns secure JSON 500', () async {
      final handler = Pipeline()
          .addMiddleware(securityHeadersMiddleware())
          .addMiddleware(errorMiddleware())
          .addHandler(
            (request) =>
                throw StateError('Confidential synthetic error details'),
          );

      final errorServer = await startHttpServer(
        handler,
        InternetAddress.loopbackIPv4,
        0,
      );

      addTearDown(() async {
        await errorServer.close(force: true);
      });

      final errorClient = http.Client();

      addTearDown(errorClient.close);

      final response = await errorClient
          .get(Uri.parse('http://127.0.0.1:${errorServer.port}/test'))
          .timeout(const Duration(seconds: 10));

      expect(response.statusCode, 500);

      expectJsonContentType(response);
      expectSecurityHeaders(response);

      final body = jsonDecode(response.body);

      expect(body['error'], 'internal_server_error');

      expect(body['message'], 'An unexpected error occurred.');

      expect(
        response.body,
        isNot(contains('Confidential synthetic error details')),
      );
    });
  });
}
