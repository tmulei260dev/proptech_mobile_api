import '../models/listing.dart';
import '../models/listing_filter.dart';
import '../models/listing_details.dart';
import '../models/listing_media.dart';
import '../models/listing_amenity.dart';
import '../models/listing_charge.dart';
import '../repositories/listing_repository.dart';

class ListingService {
  final ListingRepository repository;

  ListingService({ListingRepository? repository})
    : repository = repository ?? ListingRepository();

  Future<Map<String, dynamic>> getListings({
    int page = 1,
    int limit = 20,
    ListingFilter filter = const ListingFilter(),
  }) async {
    if (page < 1 || page > 100000) {
      throw ArgumentError('Page must be between 1 and 100000.');
    }

    if (limit < 1 || limit > 100) {
      throw ArgumentError('Limit must be between 1 and 100.');
    }

    final offset = (page - 1) * limit;

    final listings = await repository.findAll(
      limit: limit,
      offset: offset,
      filter: filter,
    );

    final total = await repository.countAll(filter: filter);

    final totalPages = (total + limit - 1) ~/ limit;

    return {
      'data': listings.map((listing) => listing.toJson()).toList(),
      'pagination': {
        'page': page,
        'limit': limit,
        'total_records': total,
        'total_pages': totalPages,
        'has_next_page': page < totalPages,
        'has_previous_page': page > 1,
      },
    };
  }

  void _validateListingId(int id) {
    if (id < 1) {
      throw ArgumentError('Listing ID must be a positive integer.');
    }
  }

  // Retrieve basic listing information.
  Future<Listing?> getListingById(int id) async {
    _validateListingId(id);

    return repository.findById(id);
  }

  // Retrieve comprehensive listing information.
  Future<ListingDetails?> getListingDetails(int id) async {
    _validateListingId(id);

    final listing = await repository.findById(id);

    if (listing == null) {
      return null;
    }

    final (media, amenities, charges) = await (
      repository.findMediaByListingId(id),
      repository.findAmenitiesByListingId(id),
      repository.findChargesByListingId(id),
    ).wait;

    return ListingDetails(
      listing: listing,
      media: media,
      amenities: amenities,
      charges: charges,
    );
  }

  // Retrieve listing media independently.
  Future<List<ListingMedia>?> getListingMedia(int id) async {
    _validateListingId(id);

    if (!await repository.existsById(id)) {
      return null;
    }

    return repository.findMediaByListingId(id);
  }

  // Retrieve listing amenities independently.
  Future<List<ListingAmenity>?> getListingAmenities(int id) async {
    _validateListingId(id);

    if (!await repository.existsById(id)) {
      return null;
    }

    return repository.findAmenitiesByListingId(id);
  }

  // Retrieve listing charges independently.
  Future<List<ListingCharge>?> getListingCharges(int id) async {
    _validateListingId(id);

    if (!await repository.existsById(id)) {
      return null;
    }

    return repository.findChargesByListingId(id);
  }
}
