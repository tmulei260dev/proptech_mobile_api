import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'routes/readiness_routes.dart';

import 'routes/health_routes.dart';

Handler createApp() {
  final router = Router();

  // Original learning endpoints.
  router.get('/', _rootHandler);
  router.get('/echo/<message>', _echoHandler);

  // Mount version 1 of the PropTech API.
  router.mount('/api/v1/', HealthRoutes().router.call);

  router.get('/api/v1/ready', readinessHandler);

  // Configure middleware and return the application handler.
  return Pipeline().addMiddleware(logRequests()).addHandler(router.call);
}

Response _rootHandler(Request request) {
  return Response.ok('Hello, World!\n');
}

Response _echoHandler(Request request) {
  final message = request.params['message'];

  return Response.ok('$message\n');
}
