import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'middleware/error_middleware.dart';
import 'middleware/security_headers_middleware.dart';

import 'routes/health_routes.dart';
import 'routes/readiness_routes.dart';
import 'routes/listing_routes.dart';
import 'routes/reference_routes.dart';

Handler createApp({ListingRoutes? listingRoutes}) {
  final listings = listingRoutes ?? ListingRoutes();
  final referenceRoutes = ReferenceRoutes();

  final router = Router();

  // --------------------------------------------------
  // ORIGINAL LEARNING ENDPOINTS
  // --------------------------------------------------

  router.get('/', _rootHandler);

  router.get('/echo/<message>', _echoHandler);

  // --------------------------------------------------
  // HEALTH AND DATABASE READINESS
  // --------------------------------------------------

  router.mount('/api/v1/', HealthRoutes().router.call);

  router.get('/api/v1/ready', readinessHandler);

  // --------------------------------------------------
  // MARKETPLACE REFERENCE DATA
  // --------------------------------------------------

  router.get('/api/v1/counties', referenceRoutes.getCounties);

  router.get('/api/v1/localities', referenceRoutes.getLocalities);

  router.get('/api/v1/property-types', referenceRoutes.getPropertyTypes);

  router.get('/api/v1/amenities', referenceRoutes.getAmenities);

  // --------------------------------------------------
  // PUBLIC MARKETPLACE LISTINGS
  // --------------------------------------------------

  router.get('/api/v1/listings', listings.getListings);

  router.get('/api/v1/listings/<id>/media', listings.getListingMedia);

  router.get('/api/v1/listings/<id>/amenities', listings.getListingAmenities);

  router.get('/api/v1/listings/<id>/charges', listings.getListingCharges);

  router.get('/api/v1/listings/<id>', listings.getListingById);

  // --------------------------------------------------
  // APPLICATION MIDDLEWARE
  // --------------------------------------------------

  return Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(securityHeadersMiddleware())
      .addMiddleware(errorMiddleware())
      .addHandler(router.call);
}

// --------------------------------------------------
// ORIGINAL LEARNING HANDLERS
// --------------------------------------------------

Response _rootHandler(Request request) {
  return Response.ok('Hello, World!\n');
}

Response _echoHandler(Request request) {
  final message = request.params['message'];

  return Response.ok('$message\n');
}
