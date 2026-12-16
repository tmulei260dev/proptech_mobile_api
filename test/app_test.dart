import 'dart:convert';

import 'package:proptech_mobile_api/app.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  final app = createApp();

  group('PropTech Mobile API', () {
    test('Root endpoint returns HTTP 200', () async {
      final response = await app(
        Request('GET', Uri.parse('http://localhost/')),
      );

      expect(response.statusCode, 200);
      expect(await response.readAsString(), 'Hello, World!\n');
    });

    test('Health endpoint returns valid JSON', () async {
      final response = await app(
        Request('GET', Uri.parse('http://localhost/api/v1/health')),
      );

      expect(response.statusCode, 200);

      expect(response.headers['content-type'], contains('application/json'));

      final data = jsonDecode(await response.readAsString());

      expect(data['status'], 'ok');
      expect(data['service'], 'proptech-mobile-api');
      expect(data['api_version'], 'v1');
      expect(data['timestamp'], isA<String>());
    });

    test('Health endpoint does not require authentication', () async {
      final response = await app(
        Request('GET', Uri.parse('http://localhost/api/v1/health')),
      );

      expect(response.statusCode, 200);
    });

    test('Unknown endpoint returns HTTP 404', () async {
      final response = await app(
        Request('GET', Uri.parse('http://localhost/unknown')),
      );

      expect(response.statusCode, 404);
    });

    test('Readiness endpoint returns HTTP 503 '
        'when database is not initialized', () async {
      final handler = createApp();

      final response = await handler(
        Request('GET', Uri.parse('http://localhost/api/v1/ready')),
      );

      expect(response.statusCode, 503);

      final body =
          jsonDecode(await response.readAsString()) as Map<String, dynamic>;

      expect(body['status'], 'unavailable');
      expect(body['database'], 'unavailable');
    });
  });
}
