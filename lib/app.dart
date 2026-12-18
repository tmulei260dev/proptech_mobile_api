import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'routes/health_routes.dart';
import 'routes/readiness_routes.dart';
import 'routes/listing_routes.dart';

Handler createApp() {
  final listingRoutes = ListingRoutes();
  final router = Router();

  // Original learning endpoints.
  router.get('/', _rootHandler);

  router.get('/echo/<message>', _echoHandler);

  // Mount version 1 of the PropTech API.
  router.mount('/api/v1/', HealthRoutes().router.call);

  // Database readiness.
  router.get('/api/v1/ready', readinessHandler);

  // Public marketplace listings.
  router.get('/api/v1/listings', listingRoutes.getListings);

  // Listing media.
  router.get('/api/v1/listings/<id>/media', listingRoutes.getListingMedia);

  // Listing amenities.
  router.get(
    '/api/v1/listings/<id>/amenities',
    listingRoutes.getListingAmenities,
  );

  // Additional listing charges.
  router.get('/api/v1/listings/<id>/charges', listingRoutes.getListingCharges);

  // Comprehensive listing details.
  router.get('/api/v1/listings/<id>', listingRoutes.getListingById);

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
