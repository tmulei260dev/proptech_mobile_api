import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'routes/health_routes.dart';
import 'routes/readiness_routes.dart';
import 'routes/listing_routes.dart';
import 'routes/reference_routes.dart';

Handler createApp() {
  final listingRoutes = ListingRoutes();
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

  // All Kenyan counties.
  router.get('/api/v1/counties', referenceRoutes.getCounties);

  // Localities, including filtering and pagination.
  router.get('/api/v1/localities', referenceRoutes.getLocalities);

  // Available property types.
  router.get('/api/v1/property-types', referenceRoutes.getPropertyTypes);

  // Available property amenities.
  router.get('/api/v1/amenities', referenceRoutes.getAmenities);

  // --------------------------------------------------
  // PUBLIC MARKETPLACE LISTINGS
  // --------------------------------------------------

  // Listing retrieval, search, filtering and pagination.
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

  // --------------------------------------------------
  // APPLICATION MIDDLEWARE
  // --------------------------------------------------

  return Pipeline().addMiddleware(logRequests()).addHandler(router.call);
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
