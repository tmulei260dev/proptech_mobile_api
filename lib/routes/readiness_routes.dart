import 'package:shelf/shelf.dart';

import '../database/database.dart';
import '../utils/json_response.dart';
import '../utils/query_validation.dart';

Future<Response> readinessHandler(Request request) async {
  final validationError = rejectUnexpectedQueryParameters(request);

  if (validationError != null) {
    return validationError;
  }

  final ready = await Database.isReady();

  final data = {
    'status': ready ? 'ready' : 'unavailable',
    'service': 'proptech-mobile-api',
    'database': ready ? 'connected' : 'unavailable',
    'timestamp': DateTime.now().toUtc().toIso8601String(),
  };

  return jsonResponse(data, statusCode: ready ? 200 : 503);
}
