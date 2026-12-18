import 'dart:io';

import 'package:shelf/shelf.dart';

import '../utils/json_response.dart';

Middleware errorMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      try {
        final response = await innerHandler(request);

        final contentType = response.headers['content-type'] ?? '';

        // Preserve existing structured JSON error responses.
        if (response.statusCode == 404 &&
            !contentType.toLowerCase().contains('application/json')) {
          return jsonResponse({
            'error': 'route_not_found',
            'message': 'The requested API endpoint was not found.',
          }, statusCode: 404);
        }

        // Preserve all other existing responses.
        return response;
      } catch (error) {
        // Do not expose internal exception details to clients.
        stderr.writeln('Unhandled API error: ${error.runtimeType}');

        return jsonResponse({
          'error': 'internal_server_error',
          'message': 'An unexpected error occurred.',
        }, statusCode: 500);
      }
    };
  };
}
