import 'dart:io';

import 'package:shelf/shelf.dart';

import '../models/listing_filter.dart';
import '../services/listing_service.dart';
import '../utils/json_response.dart';
import '../utils/query_validation.dart';

class ListingRoutes {
  final ListingService service;

  ListingRoutes({ListingService? service})
    : service = service ?? ListingService();

  static const Set<String> _allowedParameters = {
    'page',
    'limit',
    'search',
    'county_id',
    'locality_id',
    'type_id',
    'bedrooms',
    'bathrooms',
    'min_rent',
    'max_rent',
    'available_from',
    'sort',
  };

  // --------------------------------------------------
  // RESPONSE HELPERS
  // --------------------------------------------------

  Response _json(int statusCode, Map<String, dynamic> body) {
    return jsonResponse(body, statusCode: statusCode);
  }

  int? _parseListingId(String value) {
    final id = int.tryParse(value);

    if (id == null || id < 1 || !RegExp(r'^[0-9]+$').hasMatch(value)) {
      return null;
    }

    return id;
  }

  Response _invalidListingId() {
    return _json(400, {
      'error': 'invalid_listing_id',
      'message': 'Listing ID must be a positive integer.',
    });
  }

  Response _listingNotFound() {
    return _json(404, {
      'error': 'listing_not_found',
      'message': 'The requested listing was not found.',
    });
  }

  Response _internalError(Object error, String resource) {
    stderr.writeln('Listing $resource retrieval failed: ${error.runtimeType}');

    return _json(500, {
      'error': 'internal_server_error',
      'message': 'Unable to retrieve $resource.',
    });
  }

  // --------------------------------------------------
  // GET /api/v1/listings
  // --------------------------------------------------

  Future<Response> getListings(Request request) async {
    try {
      validateQueryParameters(request, _allowedParameters);

      final params = request.url.queryParameters;

      final rawPage = params['page'] ?? '1';
      final rawLimit = params['limit'] ?? '20';

      final page = int.tryParse(rawPage);
      final limit = int.tryParse(rawLimit);

      final integerPattern = RegExp(r'^[0-9]+$');

      if (page == null ||
          limit == null ||
          !integerPattern.hasMatch(rawPage) ||
          !integerPattern.hasMatch(rawLimit)) {
        throw ArgumentError('Page and limit must be integers.');
      }

      final filter = ListingFilter.fromQueryParameters(params);

      final result = await service.getListings(
        page: page,
        limit: limit,
        filter: filter,
      );

      return _json(200, result);
    } on ArgumentError catch (error) {
      return invalidQueryParametersResponse(error);
    } catch (error) {
      return _internalError(error, 'listings');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/listings/<id>
  // --------------------------------------------------

  Future<Response> getListingById(Request request, String listingId) async {
    final id = _parseListingId(listingId);

    if (id == null) {
      return _invalidListingId();
    }

    final validationError = rejectUnexpectedQueryParameters(request);

    if (validationError != null) {
      return validationError;
    }

    try {
      final details = await service.getListingDetails(id);

      if (details == null) {
        return _listingNotFound();
      }

      return _json(200, {'data': details.toJson()});
    } catch (error) {
      return _internalError(error, 'listing details');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/listings/<id>/media
  // --------------------------------------------------

  Future<Response> getListingMedia(Request request, String listingId) async {
    final id = _parseListingId(listingId);

    if (id == null) {
      return _invalidListingId();
    }

    final validationError = rejectUnexpectedQueryParameters(request);

    if (validationError != null) {
      return validationError;
    }

    try {
      final media = await service.getListingMedia(id);

      if (media == null) {
        return _listingNotFound();
      }

      return _json(200, {'data': media.map((item) => item.toJson()).toList()});
    } catch (error) {
      return _internalError(error, 'listing media');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/listings/<id>/amenities
  // --------------------------------------------------

  Future<Response> getListingAmenities(
    Request request,
    String listingId,
  ) async {
    final id = _parseListingId(listingId);

    if (id == null) {
      return _invalidListingId();
    }

    final validationError = rejectUnexpectedQueryParameters(request);

    if (validationError != null) {
      return validationError;
    }

    try {
      final amenities = await service.getListingAmenities(id);

      if (amenities == null) {
        return _listingNotFound();
      }

      return _json(200, {
        'data': amenities.map((item) => item.toJson()).toList(),
      });
    } catch (error) {
      return _internalError(error, 'listing amenities');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/listings/<id>/charges
  // --------------------------------------------------

  Future<Response> getListingCharges(Request request, String listingId) async {
    final id = _parseListingId(listingId);

    if (id == null) {
      return _invalidListingId();
    }

    final validationError = rejectUnexpectedQueryParameters(request);

    if (validationError != null) {
      return validationError;
    }

    try {
      final charges = await service.getListingCharges(id);

      if (charges == null) {
        return _listingNotFound();
      }

      return _json(200, {
        'data': charges.map((item) => item.toJson()).toList(),
      });
    } catch (error) {
      return _internalError(error, 'listing charges');
    }
  }
}
