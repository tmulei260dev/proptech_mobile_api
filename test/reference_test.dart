import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:proptech_mobile_api/models/county.dart';
import 'package:proptech_mobile_api/models/locality.dart';
import 'package:proptech_mobile_api/models/property_type.dart';
import 'package:proptech_mobile_api/models/amenity.dart';
import 'package:proptech_mobile_api/repositories/reference_repository.dart';
import 'package:proptech_mobile_api/services/reference_service.dart';
import 'package:proptech_mobile_api/routes/reference_routes.dart';

// ==================================================
// FAKE REFERENCE REPOSITORY
// ==================================================

class FakeReferenceRepository extends ReferenceRepository {
  static const counties = [
    County(id: 22, name: 'Kiambu'),
    County(id: 47, name: 'Nairobi'),
  ];

  static const localities = [
    Locality(
      id: 27,
      countyId: 22,
      name: 'Kikuyu',
      slug: 'kikuyu',
      countyName: 'Kiambu',
    ),
    Locality(
      id: 9,
      countyId: 47,
      name: 'Langata',
      slug: 'langata',
      countyName: 'Nairobi',
    ),
    Locality(
      id: 4,
      countyId: 47,
      name: 'Waithaka',
      slug: 'waithaka',
      countyName: 'Nairobi',
    ),
    Locality(
      id: 12,
      countyId: 47,
      name: 'Westlands',
      slug: 'westlands',
      countyName: 'Nairobi',
    ),
  ];

  static const propertyTypes = [
    PropertyType(id: 1, name: 'Bedsitter'),
    PropertyType(id: 9, name: 'Bungalow'),
    PropertyType(id: 4, name: 'Two bedroom'),
  ];

  static const amenities = [
    Amenity(id: 1, name: 'Borehole'),
    Amenity(id: 10, name: 'Lift'),
    Amenity(id: 6, name: 'Parking'),
  ];

  @override
  Future<List<County>> findCounties() async {
    return counties;
  }

  @override
  Future<bool> countyExists(int countyId) async {
    return counties.any((county) => county.id == countyId);
  }

  List<Locality> _filterLocalities({int? countyId, String? search}) {
    final normalizedSearch = search?.toLowerCase();

    return localities.where((locality) {
      final matchesCounty = countyId == null || locality.countyId == countyId;

      final matchesSearch =
          normalizedSearch == null ||
          locality.name.toLowerCase().contains(normalizedSearch) ||
          locality.countyName.toLowerCase().contains(normalizedSearch);

      return matchesCounty && matchesSearch;
    }).toList();
  }

  @override
  Future<List<Locality>> findLocalities({
    required int limit,
    required int offset,
    int? countyId,
    String? search,
  }) async {
    return _filterLocalities(
      countyId: countyId,
      search: search,
    ).skip(offset).take(limit).toList();
  }

  @override
  Future<int> countLocalities({int? countyId, String? search}) async {
    return _filterLocalities(countyId: countyId, search: search).length;
  }

  @override
  Future<List<PropertyType>> findPropertyTypes() async {
    return propertyTypes;
  }

  @override
  Future<List<Amenity>> findAmenities() async {
    return amenities;
  }
}

// ==================================================
// TEST HELPERS
// ==================================================

Request createRequest(String path) {
  return Request('GET', Uri.parse('http://localhost:8080/api/v1/$path'));
}

Future<Map<String, dynamic>> decodeResponse(Response response) async {
  return jsonDecode(await response.readAsString()) as Map<String, dynamic>;
}

// ==================================================
// AUTOMATED TESTS
// ==================================================

void main() {
  late ReferenceService service;
  late ReferenceRoutes routes;

  setUp(() {
    service = ReferenceService(repository: FakeReferenceRepository());

    routes = ReferenceRoutes(service: service);
  });

  // --------------------------------------------------
  // MODEL TESTS
  // --------------------------------------------------

  group('Reference data models', () {
    test('County model serializes correctly', () {
      final county = County.fromMap({'id': 47, 'name': 'Nairobi'});

      expect(county.toJson(), {'id': 47, 'name': 'Nairobi'});
    });

    test('Locality model serializes correctly', () {
      final locality = Locality.fromMap({
        'id': 9,
        'county_id': 47,
        'name': 'Langata',
        'slug': 'langata',
        'county_name': 'Nairobi',
      });

      expect(locality.toJson(), {
        'id': 9,
        'county_id': 47,
        'name': 'Langata',
        'slug': 'langata',
        'county_name': 'Nairobi',
      });
    });

    test('PropertyType model serializes correctly', () {
      final type = PropertyType.fromMap({'id': 4, 'name': 'Two bedroom'});

      expect(type.toJson(), {'id': 4, 'name': 'Two bedroom'});
    });

    test('Amenity model serializes correctly', () {
      final amenity = Amenity.fromMap({'id': 6, 'name': 'Parking'});

      expect(amenity.toJson(), {'id': 6, 'name': 'Parking'});
    });
  });

  // --------------------------------------------------
  // SERVICE TESTS
  // --------------------------------------------------

  group('Reference service', () {
    test('Retrieves counties', () async {
      final result = await service.getCounties();

      expect(result.length, 2);
      expect(result.last.name, 'Nairobi');
    });

    test('Retrieves all localities', () async {
      final result = await service.getLocalities();

      expect(result['data'], hasLength(4));
      expect(result['pagination']['total_records'], 4);
    });

    test('Filters localities by county', () async {
      final result = await service.getLocalities(countyId: 47);

      final data = result['data'] as List;

      expect(data.length, 3);
      expect(data.every((item) => item['county_id'] == 47), isTrue);
    });

    test('Search is case-insensitive', () async {
      final lower = await service.getLocalities(search: 'lang');

      final upper = await service.getLocalities(search: 'LANG');

      expect(lower['data'], upper['data']);
      expect(lower['data'], hasLength(1));
      expect(lower['data'][0]['name'], 'Langata');
    });

    test('Search terms are trimmed', () async {
      final result = await service.getLocalities(search: '  Langata  ');

      expect(result['data'], hasLength(1));
    });

    test('Blank search is treated as no filter', () async {
      final result = await service.getLocalities(search: '   ');

      expect(result['data'], hasLength(4));
    });

    test('Search can match county names', () async {
      final result = await service.getLocalities(search: 'Nairobi');

      expect(result['data'], hasLength(3));
    });

    test('Combines county and search filters', () async {
      final result = await service.getLocalities(countyId: 47, search: 'west');

      expect(result['data'], hasLength(1));
      expect(result['data'][0]['name'], 'Westlands');
    });

    test('Pagination metadata is correct', () async {
      final result = await service.getLocalities(page: 1, limit: 2);

      expect(result['data'], hasLength(2));

      expect(result['pagination'], {
        'page': 1,
        'limit': 2,
        'total_records': 4,
        'total_pages': 2,
        'has_next_page': true,
        'has_previous_page': false,
      });
    });

    test('Pagination does not overlap', () async {
      final first = await service.getLocalities(page: 1, limit: 2);

      final second = await service.getLocalities(page: 2, limit: 2);

      final firstIds = (first['data'] as List)
          .map((item) => item['id'])
          .toSet();

      final secondIds = (second['data'] as List)
          .map((item) => item['id'])
          .toSet();

      expect(firstIds.intersection(secondIds), isEmpty);

      expect(second['pagination']['has_previous_page'], isTrue);

      expect(second['pagination']['has_next_page'], isFalse);
    });

    test('No matching localities returns empty data', () async {
      final result = await service.getLocalities(search: 'nonexistentxyz');

      expect(result['data'], isEmpty);
      expect(result['pagination']['total_records'], 0);
      expect(result['pagination']['total_pages'], 0);
    });

    test('Out-of-range page returns empty data', () async {
      final result = await service.getLocalities(page: 100, limit: 2);

      expect(result['data'], isEmpty);
      expect(result['pagination']['total_records'], 4);
    });

    test('Rejects invalid page', () async {
      await expectLater(service.getLocalities(page: 0), throwsArgumentError);
    });

    test('Rejects invalid limit', () async {
      await expectLater(service.getLocalities(limit: 101), throwsArgumentError);
    });

    test('Rejects invalid county ID', () async {
      await expectLater(
        service.getLocalities(countyId: 48),
        throwsArgumentError,
      );
    });

    test('Rejects county missing from repository', () async {
      await expectLater(
        service.getLocalities(countyId: 39),
        throwsArgumentError,
      );
    });

    test('Rejects excessively long search', () async {
      await expectLater(
        service.getLocalities(search: 'a' * 101),
        throwsArgumentError,
      );
    });

    test('Retrieves property types', () async {
      final result = await service.getPropertyTypes();

      expect(result.length, 3);
    });

    test('Retrieves amenities', () async {
      final result = await service.getAmenities();

      expect(result.length, 3);
    });
  });

  // --------------------------------------------------
  // API ROUTE TESTS
  // --------------------------------------------------

  group('Reference API routes', () {
    test('Counties endpoint returns HTTP 200', () async {
      final response = await routes.getCounties(createRequest('counties'));

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['total_records'], 2);
      expect(body['data'], hasLength(2));

      expect(response.headers['content-type'], contains('application/json'));
    });

    test('Localities endpoint returns HTTP 200', () async {
      final response = await routes.getLocalities(createRequest('localities'));

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['data'], hasLength(4));
      expect(body['pagination']['total_records'], 4);
    });

    test('Property types endpoint returns HTTP 200', () async {
      final response = await routes.getPropertyTypes(
        createRequest('property-types'),
      );

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['total_records'], 3);
    });

    test('Amenities endpoint returns HTTP 200', () async {
      final response = await routes.getAmenities(createRequest('amenities'));

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['total_records'], 3);
    });

    test('Locality endpoint applies county filter', () async {
      final response = await routes.getLocalities(
        createRequest('localities?county_id=47'),
      );

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['data'], hasLength(3));
    });

    test('Locality endpoint applies pagination', () async {
      final response = await routes.getLocalities(
        createRequest('localities?page=2&limit=2'),
      );

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['data'], hasLength(2));
      expect(body['pagination']['page'], 2);
    });

    test('No search results returns HTTP 200', () async {
      final response = await routes.getLocalities(
        createRequest('localities?search=nonexistentxyz'),
      );

      final body = await decodeResponse(response);

      expect(response.statusCode, 200);
      expect(body['data'], isEmpty);
    });

    final invalidQueries = [
      'county_id=0',
      'county_id=48',
      'county_id=-1',
      'county_id=abc',
      'county_id=',
      'page=0',
      'page=-1',
      'page=abc',
      'limit=0',
      'limit=101',
      'limit=abc',
      'county_id=47&county_id=22',
      'search=lang&search=nairobi',
      'unsupported=value',
      'search=${'a' * 101}',
    ];

    for (final query in invalidQueries) {
      test('Rejects invalid query: $query', () async {
        final response = await routes.getLocalities(
          createRequest('localities?$query'),
        );

        final body = await decodeResponse(response);

        expect(response.statusCode, 400);
        expect(body['error'], 'invalid_parameters');
      });
    }

    test('Counties rejects unsupported parameters', () async {
      final response = await routes.getCounties(
        createRequest('counties?unsupported=value'),
      );

      expect(response.statusCode, 400);
    });

    test('Property types rejects unsupported parameters', () async {
      final response = await routes.getPropertyTypes(
        createRequest('property-types?page=1'),
      );

      expect(response.statusCode, 400);
    });

    test('Amenities rejects unsupported parameters', () async {
      final response = await routes.getAmenities(
        createRequest('amenities?limit=10'),
      );

      expect(response.statusCode, 400);
    });
  });
}
