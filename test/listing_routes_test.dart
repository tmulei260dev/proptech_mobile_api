import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/models/listing.dart';
import 'package:proptech_mobile_api/models/listing_filter.dart';
import 'package:proptech_mobile_api/models/listing_media.dart';
import 'package:proptech_mobile_api/models/listing_amenity.dart';
import 'package:proptech_mobile_api/models/listing_charge.dart';
import 'package:proptech_mobile_api/routes/listing_routes.dart';
import 'package:proptech_mobile_api/services/listing_service.dart';

import 'listing_test.dart'
    show
        FakeListingRepository,
        sampleListing,
        sampleMedia,
        sampleAmenity,
        sampleCharge;

class RecordingRepository extends FakeListingRepository {
  int? limitSeen;
  int? offsetSeen;
  ListingFilter? filterSeen;
  ListingFilter? countFilter;
  bool empty = false;
  bool emptyChildren = false;
  String? failure;
  int childCalls = 0;

  void check(String operation) {
    if (failure == operation) {
      throw StateError('Confidential synthetic repository failure');
    }
  }

  @override
  Future<List<Listing>> findAll({
    required int limit,
    required int offset,
    ListingFilter filter = const ListingFilter(),
  }) async {
    check('findAll');
    limitSeen = limit;
    offsetSeen = offset;
    filterSeen = filter;
    return empty || offset >= 3 ? [] : [sampleListing];
  }

  @override
  Future<int> countAll({ListingFilter filter = const ListingFilter()}) async {
    check('countAll');
    countFilter = filter;
    return empty ? 0 : 3;
  }

  @override
  Future<Listing?> findById(int id) async {
    check('findById');
    return super.findById(id);
  }

  @override
  Future<bool> existsById(int id) async {
    check('existsById');
    return super.existsById(id);
  }

  @override
  Future<List<ListingMedia>> findMediaByListingId(int listingId) async {
    childCalls++;
    check('media');
    return emptyChildren ? [] : await super.findMediaByListingId(listingId);
  }

  @override
  Future<List<ListingAmenity>> findAmenitiesByListingId(int listingId) async {
    childCalls++;
    check('amenities');
    return emptyChildren ? [] : await super.findAmenitiesByListingId(listingId);
  }

  @override
  Future<List<ListingCharge>> findChargesByListingId(int listingId) async {
    childCalls++;
    check('charges');
    return emptyChildren ? [] : await super.findChargesByListingId(listingId);
  }
}

const listingKeys = {
  'id',
  'title',
  'slug',
  'description',
  'monthly_rent',
  'deposit',
  'currency',
  'available_from',
  'last_confirmed_at',
  'published_at',
  'bedrooms',
  'bathrooms',
  'type_id',
  'property_type',
  'locality_id',
  'locality_name',
  'county_id',
  'county_name',
  'thumbnail_url',
};

void main() {
  late RecordingRepository repository;
  late Handler handler;

  setUp(() {
    repository = RecordingRepository();
    handler = createApp(
      listingRoutes: ListingRoutes(
        service: ListingService(repository: repository),
      ),
    );
  });

  Future<Map<String, dynamic>> get(String suffix, {int status = 200}) async {
    final response = await handler(
      Request('GET', Uri.parse('http://127.0.0.1/api/v1/listings$suffix')),
    );
    expect(response.statusCode, status);
    expect(response.headers['content-type'], contains('application/json'));
    expect(response.headers['cache-control'], 'no-store');
    expect(response.headers['x-content-type-options'], 'nosniff');
    expect(response.headers['x-frame-options'], 'DENY');
    final raw = await response.readAsString();
    expect(raw, isNot(contains('Confidential synthetic repository failure')));
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  test('Default collection response and public field allowlist', () async {
    final body = await get('');
    expect(body.keys, unorderedEquals(['data', 'pagination']));
    final item = (body['data'] as List).single as Map<String, dynamic>;
    expect(item.keys, unorderedEquals(listingKeys));
    expect(item, sampleListing.toJson());
    expect(body['pagination'], {
      'page': 1,
      'limit': 20,
      'total_records': 3,
      'total_pages': 1,
      'has_next_page': false,
      'has_previous_page': false,
    });
    expect(repository.limitSeen, 20);
    expect(repository.offsetSeen, 0);
    expect(repository.filterSeen!.sort, ListingSort.newest);
  });

  test('First page has next page', () async {
    final body = await get('?page=1&limit=1');
    expect(body['pagination'], {
      'page': 1,
      'limit': 1,
      'total_records': 3,
      'total_pages': 3,
      'has_next_page': true,
      'has_previous_page': false,
    });
  });

  test('Middle page forwards offset and limit', () async {
    final body = await get('?page=2&limit=1');
    expect(repository.offsetSeen, 1);
    expect(repository.limitSeen, 1);
    expect(body['pagination']['has_next_page'], isTrue);
    expect(body['pagination']['has_previous_page'], isTrue);
  });

  test('Last page has no next page', () async {
    final body = await get('?page=3&limit=1');
    expect(body['pagination']['has_next_page'], isFalse);
    expect(body['pagination']['has_previous_page'], isTrue);
  });

  test('Out of range page retains total records', () async {
    final body = await get('?page=4&limit=1');
    expect(body['data'], isEmpty);
    expect(body['pagination']['total_records'], 3);
    expect(body['pagination']['total_pages'], 3);
  });

  test('Empty search results are successful', () async {
    repository.empty = true;
    final body = await get('?search=nonexistent');
    expect(body['data'], isEmpty);
    expect(body['pagination']['total_records'], 0);
    expect(body['pagination']['total_pages'], 0);
    expect(body['pagination']['has_next_page'], isFalse);
  });

  test('All filters reach both repository queries', () async {
    await get(
      '?search=%20Langata%20&county_id=47&locality_id=9&type_id=9'
      '&bedrooms=3&bathrooms=1&min_rent=20000.00&max_rent=30000.00'
      '&available_from=2026-12-31&sort=rent_asc',
    );
    final filter = repository.filterSeen!;
    expect(filter.search, 'Langata');
    expect(filter.countyId, 47);
    expect(filter.localityId, 9);
    expect(filter.typeId, 9);
    expect(filter.bedrooms, 3);
    expect(filter.bathrooms, 1);
    expect(filter.minRent, '20000.00');
    expect(filter.maxRent, '30000.00');
    expect(filter.availableFrom, DateTime(2026, 12, 31));
    expect(filter.sort, ListingSort.rentAsc);
    expect(repository.countFilter, same(filter));
  });

  test('Blank search is normalized', () async {
    await get('?search=%20%20');
    expect(repository.filterSeen!.search, isNull);
  });

  for (final entry in {
    'newest': ListingSort.newest,
    'oldest': ListingSort.oldest,
    'rent_asc': ListingSort.rentAsc,
    'rent_desc': ListingSort.rentDesc,
    'bedrooms_asc': ListingSort.bedroomsAsc,
    'bedrooms_desc': ListingSort.bedroomsDesc,
  }.entries) {
    test('Sort ${entry.key} reaches repository', () async {
      await get('?sort=${entry.key}');
      expect(repository.filterSeen!.sort, entry.value);
    });
  }

  test('Details contain only public fields and child collections', () async {
    final body = await get('/129');
    expect(body.keys, unorderedEquals(['data']));
    final data = body['data'] as Map<String, dynamic>;
    expect(
      data.keys,
      unorderedEquals({...listingKeys, 'media', 'amenities', 'charges'}),
    );
    expect(data, {
      ...sampleListing.toJson(),
      'media': [sampleMedia.toJson()],
      'amenities': [sampleAmenity.toJson()],
      'charges': [sampleCharge.toJson()],
    });
    expect(repository.childCalls, 3);
  });

  test('Details support empty child collections', () async {
    repository.emptyChildren = true;
    final body = await get('/129');
    for (final key in ['media', 'amenities', 'charges']) {
      expect(body['data'][key], isEmpty);
    }
  });

  final children = {
    'media': (
      sampleMedia.toJson(),
      ['id', 'listing_id', 'media_type', 'url', 'alt_text', 'sort_order'],
    ),
    'amenities': (
      sampleAmenity.toJson(),
      ['listing_id', 'amenity_id', 'amenity_name'],
    ),
    'charges': (
      sampleCharge.toJson(),
      [
        'id',
        'listing_id',
        'name',
        'amount',
        'currency',
        'frequency',
        'required',
      ],
    ),
  };
  for (final entry in children.entries) {
    test('${entry.key} returns exact public fields', () async {
      final body = await get('/129/${entry.key}');
      expect(body.keys, unorderedEquals(['data']));
      final item = (body['data'] as List).single as Map<String, dynamic>;
      expect(item.keys, unorderedEquals(entry.value.$2));
      expect(item, entry.value.$1);
    });
    test('${entry.key} supports empty collection', () async {
      repository.emptyChildren = true;
      expect((await get('/129/${entry.key}'))['data'], isEmpty);
    });
  }

  for (final suffix in ['', '/media', '/amenities', '/charges']) {
    test('Missing listing $suffix returns 404 without child lookup', () async {
      final body = await get('/999$suffix', status: 404);
      expect(body, {
        'error': 'listing_not_found',
        'message': 'The requested listing was not found.',
      });
      expect(repository.childCalls, 0);
    });
  }

  for (final scenario in [
    ('findAll', '', 'listings'),
    ('countAll', '', 'listings'),
    ('findById', '/129', 'listing details'),
    ('media', '/129', 'listing details'),
    ('amenities', '/129', 'listing details'),
    ('charges', '/129', 'listing details'),
    ('existsById', '/129/media', 'listing media'),
    ('existsById', '/129/amenities', 'listing amenities'),
    ('existsById', '/129/charges', 'listing charges'),
    ('media', '/129/media', 'listing media'),
    ('amenities', '/129/amenities', 'listing amenities'),
    ('charges', '/129/charges', 'listing charges'),
  ]) {
    test(
      'Failure ${scenario.$1} at ${scenario.$2} returns secure 500',
      () async {
        repository.failure = scenario.$1;
        final body = await get(scenario.$2, status: 500);
        expect(body, {
          'error': 'internal_server_error',
          'message': 'Unable to retrieve ${scenario.$3}.',
        });
      },
    );
  }
}
