import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/server/http_server.dart';
import 'package:proptech_mobile_api/utils/query_validation.dart';

Request createRequest(String path) {
  return Request('GET', Uri.parse('http://localhost$path'));
}

void main() {
  // --------------------------------------------------
  // QUERY VALIDATION UTILITY TESTS
  // --------------------------------------------------

  group('Query validation utility', () {
    test('Accepts requests without query parameters', () {
      expect(
        () => validateQueryParameters(createRequest('/test'), const <String>{}),
        returnsNormally,
      );
    });

    test('Accepts one supported parameter', () {
      expect(
        () => validateQueryParameters(createRequest('/test?page=1'), const {
          'page',
        }),
        returnsNormally,
      );
    });

    test('Accepts multiple supported parameters', () {
      expect(
        () => validateQueryParameters(
          createRequest('/test?page=1&limit=20'),
          const {'page', 'limit'},
        ),
        returnsNormally,
      );
    });

    test('Rejects unsupported parameters', () {
      expect(
        () => validateQueryParameters(
          createRequest('/test?unknown=value'),
          const {'page'},
        ),
        throwsArgumentError,
      );
    });

    test('Rejects repeated parameters with different values', () {
      expect(
        () => validateQueryParameters(
          createRequest('/test?page=1&page=2'),
          const {'page'},
        ),
        throwsArgumentError,
      );
    });

    test('Rejects repeated parameters with identical values', () {
      expect(
        () => validateQueryParameters(
          createRequest('/test?page=1&page=1'),
          const {'page'},
        ),
        throwsArgumentError,
      );
    });

    test('Rejects percent-encoded duplicate parameter names', () {
      expect(
        () => validateQueryParameters(
          createRequest('/test?page=1&%70age=2'),
          const {'page'},
        ),
        throwsArgumentError,
      );
    });

    test('Parameter names are case-sensitive', () {
      expect(
        () => validateQueryParameters(createRequest('/test?Page=1'), const {
          'page',
        }),
        throwsArgumentError,
      );
    });

    test('Empty supported values are left to value validation', () {
      expect(
        () => validateQueryParameters(createRequest('/test?search='), const {
          'search',
        }),
        returnsNormally,
      );
    });

    test('No-parameter helper returns null for valid requests', () {
      expect(rejectUnexpectedQueryParameters(createRequest('/test')), isNull);
    });

    test('No-parameter helper returns standardized JSON 400', () async {
      final response = rejectUnexpectedQueryParameters(
        createRequest('/test?debug=true'),
      );

      expect(response, isNotNull);

      final rejected = response!;

      expect(rejected.statusCode, 400);

      expect(rejected.headers['content-type'], contains('application/json'));

      expect(rejected.headers['cache-control'], 'no-store');

      final body = jsonDecode(await rejected.readAsString());

      expect(body['error'], 'invalid_parameters');

      expect(body['message'], 'Unsupported query parameter: debug.');
    });

    test('Repeated parameters produce the expected error message', () async {
      try {
        validateQueryParameters(createRequest('/test?page=1&page=2'), const {
          'page',
        });

        fail('Expected repeated parameter validation to fail.');
      } on ArgumentError catch (error) {
        final response = invalidQueryParametersResponse(error);

        final body = jsonDecode(await response.readAsString());

        expect(response.statusCode, 400);

        expect(body['message'], 'Query parameter page must not be repeated.');
      }
    });
  });

  // --------------------------------------------------
  // APPLICATION ROUTE VALIDATION TESTS
  // --------------------------------------------------

  group('Public API query validation', () {
    final app = createApp();

    final endpoints = [
      '/api/v1/health',
      '/api/v1/ready',
      '/api/v1/listings',
      '/api/v1/listings/129',
      '/api/v1/listings/129/media',
      '/api/v1/listings/129/amenities',
      '/api/v1/listings/129/charges',
      '/api/v1/counties',
      '/api/v1/localities',
      '/api/v1/property-types',
      '/api/v1/amenities',
    ];

    for (final endpoint in endpoints) {
      test('$endpoint rejects unsupported parameters', () async {
        final response = await app(
          createRequest('$endpoint?unsupported=value'),
        );

        expect(response.statusCode, 400);

        expect(response.headers['content-type'], contains('application/json'));

        expect(response.headers['cache-control'], 'no-store');

        expect(response.headers['x-content-type-options'], 'nosniff');

        final body = jsonDecode(await response.readAsString());

        expect(body['error'], 'invalid_parameters');

        expect(body['message'], 'Unsupported query parameter: unsupported.');
      });
    }

    final repeatedParameterRequests = [
      '/api/v1/listings?page=1&page=2',
      '/api/v1/listings?limit=20&limit=20',
      '/api/v1/listings?search=langata&search=kikuyu',
      '/api/v1/listings?page=1&%70age=2',
      '/api/v1/localities?county_id=47&county_id=22',
      '/api/v1/localities?search=nairobi&search=kiambu',
    ];

    for (final path in repeatedParameterRequests) {
      test('Rejects repeated parameter request: $path', () async {
        final response = await app(createRequest(path));

        expect(response.statusCode, 400);

        final body = jsonDecode(await response.readAsString());

        expect(body['error'], 'invalid_parameters');

        expect(body['message'], contains('must not be repeated'));
      });
    }

    test('Invalid listing ID retains validation priority', () async {
      final response = await app(
        createRequest('/api/v1/listings/abc?unsupported=value'),
      );

      expect(response.statusCode, 400);

      final body = jsonDecode(await response.readAsString());

      expect(body['error'], 'invalid_listing_id');
    });

    test('Valid health request remains HTTP 200', () async {
      final response = await app(createRequest('/api/v1/health'));

      expect(response.statusCode, 200);
    });

    test('Valid readiness request preserves HTTP 503', () async {
      final response = await app(createRequest('/api/v1/ready'));

      expect(response.statusCode, 503);
    });

    test('Unknown route remains HTTP 404', () async {
      final response = await app(
        createRequest('/api/v1/nonexistent?unsupported=value'),
      );

      expect(response.statusCode, 404);

      final body = jsonDecode(await response.readAsString());

      expect(body['error'], 'route_not_found');
    });

    test('Legacy root endpoint remains unchanged', () async {
      final response = await app(createRequest('/?unsupported=value'));

      expect(response.statusCode, 200);

      expect(await response.readAsString(), 'Hello, World!\n');
    });
  });

  // --------------------------------------------------
  // ACTUAL HTTP TRANSPORT VALIDATION
  // --------------------------------------------------

  group('Query validation over HTTP', () {
    late HttpServer server;
    late http.Client client;
    late String baseUrl;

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

    final invalidRequests = [
      '/api/v1/health?debug=true',
      '/api/v1/ready?debug=true',
      '/api/v1/listings/129?include=contacts',
      '/api/v1/listings/129/media?limit=10',
      '/api/v1/listings/129/amenities?limit=10',
      '/api/v1/listings/129/charges?limit=10',
      '/api/v1/listings?page=1&page=2',
      '/api/v1/localities?county_id=47&county_id=22',
    ];

    for (final path in invalidRequests) {
      test('HTTP transport rejects $path', () async {
        final response = await client
            .get(Uri.parse('$baseUrl$path'))
            .timeout(const Duration(seconds: 10));

        expect(response.statusCode, 400);

        expect(response.headers['content-type'], contains('application/json'));

        expect(response.headers['cache-control'], 'no-store');

        expect(response.headers['x-content-type-options'], 'nosniff');

        expect(response.headers['x-frame-options'], 'DENY');

        expect(response.headers['x-xss-protection'], '0');

        expect(response.headers['referrer-policy'], 'no-referrer');

        expect(response.headers.containsKey('x-powered-by'), isFalse);

        final body = jsonDecode(response.body);

        expect(body['error'], 'invalid_parameters');
      });
    }
  });
}
