import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/middleware/error_middleware.dart';
import 'package:proptech_mobile_api/utils/json_response.dart';

void main() {
  Request createRequest(String path) {
    return Request('GET', Uri.parse('http://localhost$path'));
  }

  group('Error middleware', () {
    test('Unknown API route returns JSON 404', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/nonexistent'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 404);
      expect(response.headers['content-type'], contains('application/json'));
      expect(response.headers['cache-control'], 'no-store');
      expect(body['error'], 'route_not_found');
      expect(body['message'], 'The requested API endpoint was not found.');
    });

    test('Unknown non-API route returns JSON 404', () async {
      final app = createApp();

      final response = await app(createRequest('/nonexistent'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 404);
      expect(body['error'], 'route_not_found');
    });

    test('Existing JSON 404 is preserved', () async {
      final handler = errorMiddleware()(
        (request) => jsonResponse({
          'error': 'listing_not_found',
          'message': 'Listing not found.',
        }, statusCode: 404),
      );

      final response = await handler(createRequest('/api/v1/listings/999'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 404);
      expect(body['error'], 'listing_not_found');
    });

    test('Existing JSON 400 is preserved', () async {
      final handler = errorMiddleware()(
        (request) => jsonResponse({
          'error': 'invalid_parameters',
          'message': 'Invalid parameters.',
        }, statusCode: 400),
      );

      final response = await handler(createRequest('/api/v1/listings'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 400);
      expect(body['error'], 'invalid_parameters');
    });

    test('Successful JSON response is preserved', () async {
      final handler = errorMiddleware()(
        (request) => jsonResponse({'status': 'ok'}),
      );

      final response = await handler(createRequest('/api/v1/health'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 200);
      expect(body['status'], 'ok');
    });

    test('Successful plain-text response is preserved', () async {
      final app = createApp();

      final response = await app(createRequest('/'));

      expect(response.statusCode, 200);
      expect(await response.readAsString(), 'Hello, World!\n');
    });

    test('Unhandled synchronous exception returns JSON 500', () async {
      final handler = errorMiddleware()(
        (request) => throw StateError('Synthetic confidential error details'),
      );

      final response = await handler(createRequest('/api/v1/test'));

      final rawBody = await response.readAsString();
      final body = jsonDecode(rawBody);

      expect(response.statusCode, 500);
      expect(body['error'], 'internal_server_error');
      expect(body['message'], 'An unexpected error occurred.');
      expect(rawBody, isNot(contains('Synthetic confidential error details')));
      expect(response.headers['cache-control'], 'no-store');
    });

    test('Unhandled asynchronous exception returns JSON 500', () async {
      final handler = errorMiddleware()((request) async {
        throw StateError('Synthetic asynchronous failure');
      });

      final response = await handler(createRequest('/api/v1/test'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 500);
      expect(body['error'], 'internal_server_error');
    });

    test('Database readiness 503 response is preserved', () async {
      final app = createApp();

      final response = await app(createRequest('/api/v1/ready'));

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, 503);
      expect(body['status'], 'unavailable');
      expect(body['database'], 'unavailable');
    });
  });
}
