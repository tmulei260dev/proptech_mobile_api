import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../services/listing_service.dart';

class ListingRoutes {
  final ListingService service;

  ListingRoutes({ListingService? service})
    : service = service ?? ListingService();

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
      final params = request.url.queryParameters;

      final page = int.tryParse(params['page'] ?? '1');

      final limit = int.tryParse(params['limit'] ?? '20');

      if (page == null || limit == null) {
        return _json(400, {
          'error': 'invalid_parameters',
          'message': 'Page and limit must be integers.',
        });
      }

      final result = await service.getListings(page: page, limit: limit);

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

      if (id == null || id < 1) {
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
