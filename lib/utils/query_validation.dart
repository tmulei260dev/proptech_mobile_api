import 'package:shelf/shelf.dart';

import 'json_response.dart';

/// Validates query parameter names and rejects repeated parameters.
///
/// Individual routes and services remain responsible for validating
/// parameter values, data types, ranges and business rules.
void validateQueryParameters(Request request, Set<String> allowedParameters) {
  final parameters = request.url.queryParametersAll;

  for (final entry in parameters.entries) {
    if (!allowedParameters.contains(entry.key)) {
      throw ArgumentError('Unsupported query parameter: ${entry.key}.');
    }

    if (entry.value.length != 1) {
      throw ArgumentError('Query parameter ${entry.key} must not be repeated.');
    }
  }
}

/// Returns a standardized HTTP 400 response.
Response invalidQueryParametersResponse(ArgumentError error) {
  return jsonResponse({
    'error': 'invalid_parameters',
    'message': error.message.toString(),
  }, statusCode: 400);
}

/// Validates endpoints that do not accept query parameters.
///
/// Returns null when validation succeeds, otherwise an HTTP 400
/// response that the route can return immediately.
Response? rejectUnexpectedQueryParameters(Request request) {
  try {
    validateQueryParameters(request, const <String>{});

    return null;
  } on ArgumentError catch (error) {
    return invalidQueryParametersResponse(error);
  }
}
