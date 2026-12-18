import 'package:postgres/postgres.dart';

import '../database/database.dart';
import '../models/listing.dart';
import '../models/listing_filter.dart';
import '../models/listing_media.dart';
import '../models/listing_amenity.dart';
import '../models/listing_charge.dart';

class ListingRepository {
  static const String _columns = '''
    ml.id,
    ml.title,
    ml.slug,
    ml.description,
    ml.monthly_rent::text AS monthly_rent,
    ml.deposit::text AS deposit,
    ml.available_from::text AS available_from,
    ml.last_confirmed_at,
    ml.published_at,
    ml.bedrooms,
    ml.bathrooms,
    ml.type_id,
    ml.property_type,
    ml.locality_id,
    ml.locality_name,
    ml.county_id,
    ml.county_name,
    (
      SELECT m.url
      FROM rental.marketplace_listing_media AS m
      WHERE m.listing_id = ml.id
        AND m.media_type = 'image'
      ORDER BY m.sort_order ASC, m.id ASC
      LIMIT 1
    ) AS thumbnail_url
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
          ml.title ILIKE @search ESCAPE '!'
          OR ml.description ILIKE @search ESCAPE '!'
          OR ml.property_type ILIKE @search ESCAPE '!'
          OR ml.locality_name ILIKE @search ESCAPE '!'
          OR ml.county_name ILIKE @search ESCAPE '!'
        )
      ''');

      final escapedSearch = filter.search!
          .replaceAll('!', '!!')
          .replaceAll('%', '!%')
          .replaceAll('_', '!_');

      parameters['search'] = '%$escapedSearch%';
    }

    if (filter.countyId != null) {
      conditions.add('ml.county_id = @county_id');
      parameters['county_id'] = filter.countyId;
    }

    if (filter.localityId != null) {
      conditions.add('ml.locality_id = @locality_id');
      parameters['locality_id'] = filter.localityId;
    }

    if (filter.typeId != null) {
      conditions.add('ml.type_id = @type_id');
      parameters['type_id'] = filter.typeId;
    }

    if (filter.bedrooms != null) {
      conditions.add('ml.bedrooms = @bedrooms');
      parameters['bedrooms'] = filter.bedrooms;
    }

    if (filter.bathrooms != null) {
      conditions.add('ml.bathrooms = @bathrooms');
      parameters['bathrooms'] = filter.bathrooms;
    }

    if (filter.minRent != null) {
      conditions.add('ml.monthly_rent >= CAST(@min_rent AS numeric)');
      parameters['min_rent'] = filter.minRent;
    }

    if (filter.maxRent != null) {
      conditions.add('ml.monthly_rent <= CAST(@max_rent AS numeric)');
      parameters['max_rent'] = filter.maxRent;
    }

    if (filter.availableFrom != null) {
      conditions.add('ml.available_from <= CAST(@available_from AS date)');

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
        return 'ml.published_at DESC NULLS LAST, ml.id DESC';

      case ListingSort.oldest:
        return 'ml.published_at ASC NULLS LAST, ml.id ASC';

      case ListingSort.rentAsc:
        return 'ml.monthly_rent ASC NULLS LAST, ml.id DESC';

      case ListingSort.rentDesc:
        return 'ml.monthly_rent DESC NULLS LAST, ml.id DESC';

      case ListingSort.bedroomsAsc:
        return 'ml.bedrooms ASC NULLS LAST, ml.id DESC';

      case ListingSort.bedroomsDesc:
        return 'ml.bedrooms DESC NULLS LAST, ml.id DESC';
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
        FROM rental.marketplace_listings AS ml
        WHERE ml.id = @id
        LIMIT 1
      '''),
      parameters: {'id': id},
    );

    if (result.isEmpty) {
      return null;
    }

    return Listing.fromMap(result.first.toColumnMap());
  }

  // Check whether a listing is publicly available.
  Future<bool> existsById(int id) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT EXISTS (
          SELECT 1
          FROM rental.marketplace_listings
          WHERE id = @id
        ) AS listing_exists
      '''),
      parameters: {'id': id},
    );

    return result.first[0] as bool;
  }

  // Retrieve listing photographs and videos.
  Future<List<ListingMedia>> findMediaByListingId(int listingId) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT
          m.id,
          m.listing_id,
          m.media_type,
          m.url,
          m.alt_text,
          m.sort_order
        FROM rental.marketplace_listing_media AS m
        WHERE m.listing_id = @listing_id
          AND EXISTS (
            SELECT 1
            FROM rental.marketplace_listings AS ml
            WHERE ml.id = m.listing_id
          )
        ORDER BY m.sort_order ASC, m.id ASC
      '''),
      parameters: {'listing_id': listingId},
    );

    return result
        .map((row) => ListingMedia.fromMap(row.toColumnMap()))
        .toList();
  }

  // Retrieve listing amenities.
  Future<List<ListingAmenity>> findAmenitiesByListingId(int listingId) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT
          a.listing_id,
          a.amenity_id,
          a.amenity_name
        FROM rental.marketplace_listing_amenities AS a
        WHERE a.listing_id = @listing_id
          AND EXISTS (
            SELECT 1
            FROM rental.marketplace_listings AS ml
            WHERE ml.id = a.listing_id
          )
        ORDER BY a.amenity_name ASC, a.amenity_id ASC
      '''),
      parameters: {'listing_id': listingId},
    );

    return result
        .map((row) => ListingAmenity.fromMap(row.toColumnMap()))
        .toList();
  }

  // Retrieve additional listing charges.
  Future<List<ListingCharge>> findChargesByListingId(int listingId) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT
          c.id,
          c.listing_id,
          c.name,
          c.amount::text AS amount,
          c.frequency,
          c.required
        FROM rental.marketplace_listing_charges AS c
        WHERE c.listing_id = @listing_id
          AND EXISTS (
            SELECT 1
            FROM rental.marketplace_listings AS ml
            WHERE ml.id = c.listing_id
          )
        ORDER BY c.required DESC, c.name ASC, c.id ASC
      '''),
      parameters: {'listing_id': listingId},
    );

    return result
        .map((row) => ListingCharge.fromMap(row.toColumnMap()))
        .toList();
  }
}
