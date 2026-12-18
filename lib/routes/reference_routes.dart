import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../services/reference_service.dart';

class ReferenceRoutes {
  final ReferenceService service;

  ReferenceRoutes({ReferenceService? service})
    : service = service ?? ReferenceService();

  static const Set<String> _localityParameters = {
    'page',
    'limit',
    'county_id',
    'search',
  };

  // --------------------------------------------------
  // RESPONSE HELPERS
  // --------------------------------------------------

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

  Response _invalidParameters(String message) {
    return _json(400, {'error': 'invalid_parameters', 'message': message});
  }

  Response _internalError(Object error, String resource) {
    stderr.writeln(
      'Reference API error ($resource): '
      '${error.runtimeType}',
    );

    return _json(500, {
      'error': 'internal_server_error',
      'message': 'Unable to retrieve $resource.',
    });
  }

  // --------------------------------------------------
  // QUERY PARAMETER VALIDATION
  // --------------------------------------------------

  void _validateQueryParameters(
    Request request,
    Set<String> allowedParameters,
  ) {
    final parameters = request.url.queryParametersAll;

    for (final entry in parameters.entries) {
      if (!allowedParameters.contains(entry.key)) {
        throw ArgumentError('Unsupported query parameter: ${entry.key}.');
      }

      if (entry.value.length != 1) {
        throw ArgumentError(
          'Query parameter ${entry.key} '
          'must not be repeated.',
        );
      }
    }
  }

  int _parsePositiveInteger(
    String value,
    String parameterName, {
    required int maximum,
  }) {
    final parsed = int.tryParse(value);

    if (!RegExp(r'^[0-9]+$').hasMatch(value) ||
        parsed == null ||
        parsed < 1 ||
        parsed > maximum) {
      throw ArgumentError(
        '$parameterName must be an integer '
        'between 1 and $maximum.',
      );
    }

    return parsed;
  }

  // --------------------------------------------------
  // GET /api/v1/counties
  // --------------------------------------------------

  Future<Response> getCounties(Request request) async {
    try {
      _validateQueryParameters(request, const {});

      final counties = await service.getCounties();

      return _json(200, {
        'data': counties.map((county) => county.toJson()).toList(),
        'total_records': counties.length,
      });
    } on ArgumentError catch (error) {
      return _invalidParameters(error.message.toString());
    } catch (error) {
      return _internalError(error, 'counties');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/localities
  // --------------------------------------------------

  Future<Response> getLocalities(Request request) async {
    try {
      _validateQueryParameters(request, _localityParameters);

      final parameters = request.url.queryParameters;

      final page = _parsePositiveInteger(
        parameters['page'] ?? '1',
        'page',
        maximum: 100000,
      );

      final limit = _parsePositiveInteger(
        parameters['limit'] ?? '50',
        'limit',
        maximum: 100,
      );

      final rawCountyId = parameters['county_id'];

      final countyId = rawCountyId == null
          ? null
          : _parsePositiveInteger(rawCountyId, 'county_id', maximum: 47);

      final result = await service.getLocalities(
        page: page,
        limit: limit,
        countyId: countyId,
        search: parameters['search'],
      );

      return _json(200, result);
    } on ArgumentError catch (error) {
      return _invalidParameters(error.message.toString());
    } catch (error) {
      return _internalError(error, 'localities');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/property-types
  // --------------------------------------------------

  Future<Response> getPropertyTypes(Request request) async {
    try {
      _validateQueryParameters(request, const {});

      final propertyTypes = await service.getPropertyTypes();

      return _json(200, {
        'data': propertyTypes
            .map((propertyType) => propertyType.toJson())
            .toList(),
        'total_records': propertyTypes.length,
      });
    } on ArgumentError catch (error) {
      return _invalidParameters(error.message.toString());
    } catch (error) {
      return _internalError(error, 'property types');
    }
  }

  // --------------------------------------------------
  // GET /api/v1/amenities
  // --------------------------------------------------

  Future<Response> getAmenities(Request request) async {
    try {
      _validateQueryParameters(request, const {});

      final amenities = await service.getAmenities();

      return _json(200, {
        'data': amenities.map((amenity) => amenity.toJson()).toList(),
        'total_records': amenities.length,
      });
    } on ArgumentError catch (error) {
      return _invalidParameters(error.message.toString());
    } catch (error) {
      return _internalError(error, 'amenities');
    }
  }
}
