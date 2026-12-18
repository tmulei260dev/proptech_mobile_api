import 'package:postgres/postgres.dart';

import '../database/database.dart';
import '../models/listing.dart';
import '../models/listing_filter.dart';

class ListingRepository {
  static const String _columns = '''
    id,
    title,
    slug,
    description,
    monthly_rent::text AS monthly_rent,
    deposit::text AS deposit,
    available_from::text AS available_from,
    last_confirmed_at,
    published_at,
    bedrooms,
    bathrooms,
    type_id,
    property_type,
    locality_id,
    locality_name,
    county_id,
    county_name
  ''';

  // Build the WHERE clause and its corresponding parameters.
  ({String whereClause, Map<String, dynamic> parameters}) _buildFilters(
    ListingFilter filter,
  ) {
    final conditions = <String>[];
    final parameters = <String, dynamic>{};

    if (filter.search != null) {
      conditions.add('''
        (
          title ILIKE @search ESCAPE '!'
          OR description ILIKE @search ESCAPE '!'
          OR property_type ILIKE @search ESCAPE '!'
          OR locality_name ILIKE @search ESCAPE '!'
          OR county_name ILIKE @search ESCAPE '!'
        )
      ''');

      final escapedSearch = filter.search!
          .replaceAll('!', '!!')
          .replaceAll('%', '!%')
          .replaceAll('_', '!_');

      parameters['search'] = '%$escapedSearch%';
    }

    if (filter.countyId != null) {
      conditions.add('county_id = @county_id');
      parameters['county_id'] = filter.countyId;
    }

    if (filter.localityId != null) {
      conditions.add('locality_id = @locality_id');
      parameters['locality_id'] = filter.localityId;
    }

    if (filter.typeId != null) {
      conditions.add('type_id = @type_id');
      parameters['type_id'] = filter.typeId;
    }

    if (filter.bedrooms != null) {
      conditions.add('bedrooms = @bedrooms');
      parameters['bedrooms'] = filter.bedrooms;
    }

    if (filter.bathrooms != null) {
      conditions.add('bathrooms = @bathrooms');
      parameters['bathrooms'] = filter.bathrooms;
    }

    if (filter.minRent != null) {
      conditions.add('monthly_rent >= CAST(@min_rent AS numeric)');

      parameters['min_rent'] = filter.minRent;
    }

    if (filter.maxRent != null) {
      conditions.add('monthly_rent <= CAST(@max_rent AS numeric)');

      parameters['max_rent'] = filter.maxRent;
    }

    if (filter.availableFrom != null) {
      conditions.add('available_from <= CAST(@available_from AS date)');

      parameters['available_from'] = filter.availableFrom!
          .toIso8601String()
          .split('T')
          .first;
    }

    final whereClause = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';

    return (whereClause: whereClause, parameters: parameters);
  }

  // Only predefined SQL sorting expressions are permitted.
  String _buildOrderBy(ListingSort sort) {
    switch (sort) {
      case ListingSort.newest:
        return 'published_at DESC NULLS LAST, id DESC';

      case ListingSort.oldest:
        return 'published_at ASC NULLS LAST, id ASC';

      case ListingSort.rentAsc:
        return 'ml.monthly_rent ASC NULLS LAST, id DESC';

      case ListingSort.rentDesc:
        return 'ml.monthly_rent DESC NULLS LAST, id DESC';

      case ListingSort.bedroomsAsc:
        return 'bedrooms ASC NULLS LAST, id DESC';

      case ListingSort.bedroomsDesc:
        return 'bedrooms DESC NULLS LAST, id DESC';
    }
  }

  // Retrieve public listings with optional filters.
  Future<List<Listing>> findAll({
    required int limit,
    required int offset,
    ListingFilter filter = const ListingFilter(),
  }) async {
    final filters = _buildFilters(filter);
    final orderBy = _buildOrderBy(filter.sort);

    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT $_columns
        FROM rental.marketplace_listings AS ml
        ${filters.whereClause}
        ORDER BY $orderBy
        LIMIT @limit
        OFFSET @offset
      '''),
      parameters: {...filters.parameters, 'limit': limit, 'offset': offset},
    );

    return result.map((row) => Listing.fromMap(row.toColumnMap())).toList();
  }

  // Count all listings matching the same filters.
  Future<int> countAll({ListingFilter filter = const ListingFilter()}) async {
    final filters = _buildFilters(filter);

    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT COUNT(*) AS total
        FROM rental.marketplace_listings AS ml
        ${filters.whereClause}
      '''),
      parameters: filters.parameters,
    );

    return result.first[0] as int;
  }

  // Retrieve an individual public listing.
  Future<Listing?> findById(int id) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT $_columns
        FROM rental.marketplace_listings
        WHERE id = @id
        LIMIT 1
      '''),
      parameters: {'id': id},
    );

    if (result.isEmpty) {
      return null;
    }

    return Listing.fromMap(result.first.toColumnMap());
  }
}
