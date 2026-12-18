import '../models/county.dart';
import '../models/property_type.dart';
import '../models/amenity.dart';
import '../repositories/reference_repository.dart';

class ReferenceService {
  final ReferenceRepository repository;

  ReferenceService({ReferenceRepository? repository})
    : repository = repository ?? ReferenceRepository();

  // --------------------------------------------------
  // COUNTIES
  // --------------------------------------------------

  Future<List<County>> getCounties() async {
    return repository.findCounties();
  }

  // --------------------------------------------------
  // LOCALITIES
  // --------------------------------------------------

  Future<Map<String, dynamic>> getLocalities({
    int page = 1,
    int limit = 50,
    int? countyId,
    String? search,
  }) async {
    if (page < 1 || page > 100000) {
      throw ArgumentError('Page must be between 1 and 100000.');
    }

    if (limit < 1 || limit > 100) {
      throw ArgumentError('Limit must be between 1 and 100.');
    }

    if (countyId != null && (countyId < 1 || countyId > 47)) {
      throw ArgumentError('County ID must be between 1 and 47.');
    }

    final trimmedSearch = search?.trim();

    final normalizedSearch = trimmedSearch == null || trimmedSearch.isEmpty
        ? null
        : trimmedSearch;

    if (normalizedSearch != null && normalizedSearch.length > 100) {
      throw ArgumentError('Search must not exceed 100 characters.');
    }

    if (countyId != null) {
      final exists = await repository.countyExists(countyId);

      if (!exists) {
        throw ArgumentError('The specified county does not exist.');
      }
    }

    final offset = (page - 1) * limit;

    final (localities, total) = await (
      repository.findLocalities(
        limit: limit,
        offset: offset,
        countyId: countyId,
        search: normalizedSearch,
      ),
      repository.countLocalities(countyId: countyId, search: normalizedSearch),
    ).wait;

    final totalPages = (total + limit - 1) ~/ limit;

    return {
      'data': localities.map((locality) => locality.toJson()).toList(),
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

  // --------------------------------------------------
  // PROPERTY TYPES
  // --------------------------------------------------

  Future<List<PropertyType>> getPropertyTypes() async {
    return repository.findPropertyTypes();
  }

  // --------------------------------------------------
  // AMENITIES
  // --------------------------------------------------

  Future<List<Amenity>> getAmenities() async {
    return repository.findAmenities();
  }
}
