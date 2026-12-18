import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../utils/json_response.dart';
import '../utils/query_validation.dart';

class HealthRoutes {
  Router get router {
    final router = Router();

    router.get('/health', _healthHandler);

    return router;
  }

  Response _healthHandler(Request request) {
    final validationError = rejectUnexpectedQueryParameters(request);

    if (validationError != null) {
      return validationError;
    }

    return jsonResponse({
      'status': 'ok',
      'service': 'proptech-mobile-api',
      'api_version': 'v1',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
