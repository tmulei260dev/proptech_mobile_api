import '../models/listing.dart';
import '../models/listing_filter.dart';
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

  Future<Listing?> getListingById(int id) async {
    if (id < 1) {
      throw ArgumentError('Listing ID must be a positive integer.');
    }

    return repository.findById(id);
  }
}
