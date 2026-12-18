import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../models/listing_filter.dart';
import '../services/listing_service.dart';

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

  Response _json(int statusCode, Map<String, dynamic> body) {
    return Response(
      statusCode,
      body: jsonEncode(body),
      headers: {
        'content-type': 'application/json; charset=utf-8',
        'cache-control': 'no-store',
      },
    );
  }

  Future<Response> getListings(Request request) async {
    try {
      final allParams = request.url.queryParametersAll;

      // Reject unknown or repeated query parameters.
      for (final entry in allParams.entries) {
        if (!_allowedParameters.contains(entry.key)) {
          throw ArgumentError('Unsupported query parameter: ${entry.key}.');
        }

        if (entry.value.length != 1) {
          throw ArgumentError(
            'Query parameter ${entry.key} '
            'must not be repeated.',
          );
        }
      }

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
      return _json(400, {
        'error': 'invalid_parameters',
        'message': error.message.toString(),
      });
    } catch (error) {
      stderr.writeln('Listing retrieval failed: ${error.runtimeType}');

      return _json(500, {
        'error': 'internal_server_error',
        'message': 'Unable to retrieve listings.',
      });
    }
  }

  Future<Response> getListingById(Request request, String listingId) async {
    try {
      final id = int.tryParse(listingId);

      if (id == null || id < 1 || !RegExp(r'^[0-9]+$').hasMatch(listingId)) {
        return _json(400, {
          'error': 'invalid_listing_id',
          'message': 'Listing ID must be a positive integer.',
        });
      }

      final listing = await service.getListingById(id);

      if (listing == null) {
        return _json(404, {
          'error': 'listing_not_found',
          'message': 'The requested listing was not found.',
        });
      }

      return _json(200, {'data': listing.toJson()});
    } catch (error) {
      stderr.writeln('Listing retrieval failed: ${error.runtimeType}');

      return _json(500, {
        'error': 'internal_server_error',
        'message': 'Unable to retrieve the listing.',
      });
    }
  }
}
