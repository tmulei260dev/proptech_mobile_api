import 'package:test/test.dart';

import 'package:proptech_mobile_api/models/listing.dart';
import 'package:proptech_mobile_api/models/listing_filter.dart';
import 'package:proptech_mobile_api/models/listing_media.dart';
import 'package:proptech_mobile_api/models/listing_amenity.dart';
import 'package:proptech_mobile_api/models/listing_charge.dart';
import 'package:proptech_mobile_api/models/listing_details.dart';
import 'package:proptech_mobile_api/repositories/listing_repository.dart';
import 'package:proptech_mobile_api/services/listing_service.dart';

const sampleListing = Listing(
  id: 129,
  title: 'Test bungalow',
  slug: 'test-bungalow',
  description: 'Synthetic test listing',
  monthlyRent: '28500.00',
  deposit: '28500.00',
  availableFrom: null,
  lastConfirmedAt: null,
  publishedAt: null,
  bedrooms: 3,
  bathrooms: 1,
  typeId: 9,
  propertyType: 'Bungalow',
  localityId: 9,
  localityName: 'Langata',
  countyId: 47,
  countyName: 'Nairobi',
  thumbnailUrl: 'https://example.invalid/photo.webp',
);

const sampleMedia = ListingMedia(
  id: 1,
  listingId: 129,
  mediaType: 'image',
  url: 'https://example.invalid/photo.webp',
  altText: 'Test photograph',
  sortOrder: 1,
);

const sampleAmenity = ListingAmenity(
  listingId: 129,
  amenityId: 1,
  amenityName: 'Borehole',
);

const sampleCharge = ListingCharge(
  id: 1,
  listingId: 129,
  name: 'Water deposit',
  amount: '500.00',
  frequency: 'once',
  isRequired: true,
);

// A simulated repository that does not connect to PostgreSQL.
class FakeListingRepository extends ListingRepository {
  @override
  Future<List<Listing>> findAll({
    required int limit,
    required int offset,
    ListingFilter filter = const ListingFilter(),
  }) async {
    if (offset > 0) {
      return [];
    }

    return [sampleListing];
  }

  @override
  Future<int> countAll({ListingFilter filter = const ListingFilter()}) async {
    return 1;
  }

  @override
  Future<Listing?> findById(int id) async {
    return id == 129 ? sampleListing : null;
  }

  @override
  Future<bool> existsById(int id) async {
    return id == 129;
  }

  @override
  Future<List<ListingMedia>> findMediaByListingId(int listingId) async {
    return listingId == 129 ? [sampleMedia] : [];
  }

  @override
  Future<List<ListingAmenity>> findAmenitiesByListingId(int listingId) async {
    return listingId == 129 ? [sampleAmenity] : [];
  }

  @override
  Future<List<ListingCharge>> findChargesByListingId(int listingId) async {
    return listingId == 129 ? [sampleCharge] : [];
  }
}

void main() {
  group('Listing models', () {
    test('Listing preserves monetary precision', () {
      final json = sampleListing.toJson();

      expect(json['monthly_rent'], '28500.00');
      expect(json['deposit'], '28500.00');
      expect(json['currency'], 'KES');
    });

    test('Listing includes thumbnail URL', () {
      expect(sampleListing.toJson()['thumbnail_url'], sampleMedia.url);
    });

    test('Listing can have a null thumbnail', () {
      final map = sampleListing.toJson();
      map['thumbnail_url'] = null;

      final listing = Listing.fromMap(map);

      expect(listing.thumbnailUrl, isNull);
    });

    test('Media serializes correctly', () {
      final json = sampleMedia.toJson();

      expect(json['listing_id'], 129);
      expect(json['media_type'], 'image');
      expect(json['sort_order'], 1);
    });

    test('Amenity serializes correctly', () {
      final json = sampleAmenity.toJson();

      expect(json['amenity_id'], 1);
      expect(json['amenity_name'], 'Borehole');
    });

    test('Charge serializes correctly', () {
      final json = sampleCharge.toJson();

      expect(json['amount'], '500.00');
      expect(json['currency'], 'KES');
      expect(json['required'], isTrue);
    });

    test('Listing details combine all models', () {
      const details = ListingDetails(
        listing: sampleListing,
        media: [sampleMedia],
        amenities: [sampleAmenity],
        charges: [sampleCharge],
      );

      final json = details.toJson();

      expect(json['id'], 129);
      expect(json['media'], hasLength(1));
      expect(json['amenities'], hasLength(1));
      expect(json['charges'], hasLength(1));
    });

    test('Listing details support empty collections', () {
      const details = ListingDetails(
        listing: sampleListing,
        media: [],
        amenities: [],
        charges: [],
      );

      final json = details.toJson();

      expect(json['media'], isEmpty);
      expect(json['amenities'], isEmpty);
      expect(json['charges'], isEmpty);
    });
  });

  group('Listing filters', () {
    test('Valid combined filters are accepted', () {
      final filter = ListingFilter.fromQueryParameters({
        'county_id': '47',
        'bedrooms': '2',
        'min_rent': '20000',
        'max_rent': '27000',
        'sort': 'rent_asc',
      });

      expect(filter.countyId, 47);
      expect(filter.bedrooms, 2);
      expect(filter.minRent, '20000');
      expect(filter.maxRent, '27000');
      expect(filter.sort, ListingSort.rentAsc);
    });

    test('Invalid rent range is rejected', () {
      expect(
        () => ListingFilter.fromQueryParameters({
          'min_rent': '27000',
          'max_rent': '20000',
        }),
        throwsArgumentError,
      );
    });

    test('Invalid sort option is rejected', () {
      expect(
        () => ListingFilter.fromQueryParameters({'sort': 'invalid'}),
        throwsArgumentError,
      );
    });

    test('Invalid calendar date is rejected', () {
      expect(
        () =>
            ListingFilter.fromQueryParameters({'available_from': '2026-02-30'}),
        throwsArgumentError,
      );
    });

    test('Invalid bedroom count is rejected', () {
      expect(
        () => ListingFilter.fromQueryParameters({'bedrooms': '-1'}),
        throwsArgumentError,
      );
    });

    test('Excessively long search is rejected', () {
      expect(
        () => ListingFilter.fromQueryParameters({
          'search': List.filled(101, 'a').join(),
        }),
        throwsArgumentError,
      );
    });
  });

  group('Listing service', () {
    late ListingService service;

    setUp(() {
      service = ListingService(repository: FakeListingRepository());
    });

    test('Listings include correct pagination', () async {
      final result = await service.getListings();

      expect(result['data'], hasLength(1));

      final pagination = result['pagination'];

      expect(pagination['page'], 1);
      expect(pagination['limit'], 20);
      expect(pagination['total_records'], 1);
      expect(pagination['total_pages'], 1);
      expect(pagination['has_next_page'], isFalse);
      expect(pagination['has_previous_page'], isFalse);
    });

    test('Invalid page is rejected', () async {
      await expectLater(service.getListings(page: 0), throwsArgumentError);
    });

    test('Excessive page size is rejected', () async {
      await expectLater(service.getListings(limit: 101), throwsArgumentError);
    });

    test('Invalid listing ID is rejected', () async {
      await expectLater(service.getListingDetails(0), throwsArgumentError);
    });

    test('Comprehensive details are assembled', () async {
      final details = await service.getListingDetails(129);

      expect(details, isNotNull);
      expect(details!.listing.id, 129);
      expect(details.media, hasLength(1));
      expect(details.amenities, hasLength(1));
      expect(details.charges, hasLength(1));
    });

    test('Missing listing returns null', () async {
      expect(await service.getListingDetails(999), isNull);
    });

    test('Media can be retrieved independently', () async {
      final media = await service.getListingMedia(129);

      expect(media, hasLength(1));
    });

    test('Amenities can be retrieved independently', () async {
      final amenities = await service.getListingAmenities(129);

      expect(amenities, hasLength(1));
    });

    test('Charges can be retrieved independently', () async {
      final charges = await service.getListingCharges(129);

      expect(charges, hasLength(1));
    });

    test('Missing listing has no accessible media', () async {
      expect(await service.getListingMedia(999), isNull);
    });

    test('Missing listing has no accessible amenities', () async {
      expect(await service.getListingAmenities(999), isNull);
    });

    test('Missing listing has no accessible charges', () async {
      expect(await service.getListingCharges(999), isNull);
    });
  });
}
