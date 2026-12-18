import 'package:postgres/postgres.dart';

import '../database/database.dart';
import '../models/county.dart';
import '../models/locality.dart';
import '../models/property_type.dart';
import '../models/amenity.dart';

class ReferenceRepository {
  // --------------------------------------------------
  // COUNTIES
  // --------------------------------------------------

  Future<List<County>> findCounties() async {
    final result = await Database.publicPool.execute('''
      SELECT
        id,
        name
      FROM rental.marketplace_counties
      ORDER BY name ASC, id ASC
      ''');

    return result.map((row) => County.fromMap(row.toColumnMap())).toList();
  }

  Future<bool> countyExists(int countyId) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT EXISTS (
          SELECT 1
          FROM rental.marketplace_counties
          WHERE id = @county_id
        ) AS county_exists
        '''),
      parameters: {'county_id': countyId},
    );

    return result.first[0] as bool;
  }

  // --------------------------------------------------
  // LOCALITY FILTER BUILDER
  // --------------------------------------------------

  ({String whereClause, Map<String, dynamic> parameters})
  _buildLocalityFilters({int? countyId, String? search}) {
    final conditions = <String>[];
    final parameters = <String, dynamic>{};

    if (countyId != null) {
      conditions.add('l.county_id = @county_id');
      parameters['county_id'] = countyId;
    }

    if (search != null && search.isNotEmpty) {
      final escapedSearch = search
          .replaceAll('!', '!!')
          .replaceAll('%', '!%')
          .replaceAll('_', '!_');

      conditions.add('''
        (
          l.name ILIKE @search ESCAPE '!'
          OR c.name ILIKE @search ESCAPE '!'
        )
        ''');

      parameters['search'] = '%$escapedSearch%';
    }

    final whereClause = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';

    return (whereClause: whereClause, parameters: parameters);
  }

  // --------------------------------------------------
  // LOCALITIES
  // --------------------------------------------------

  Future<List<Locality>> findLocalities({
    required int limit,
    required int offset,
    int? countyId,
    String? search,
  }) async {
    final filters = _buildLocalityFilters(countyId: countyId, search: search);

    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT
          l.id,
          l.county_id,
          l.name,
          l.slug,
          c.name AS county_name
        FROM rental.marketplace_localities AS l
        INNER JOIN rental.marketplace_counties AS c
          ON c.id = l.county_id
        ${filters.whereClause}
        ORDER BY l.name ASC, c.name ASC, l.id ASC
        LIMIT @limit
        OFFSET @offset
        '''),
      parameters: {...filters.parameters, 'limit': limit, 'offset': offset},
    );

    return result.map((row) => Locality.fromMap(row.toColumnMap())).toList();
  }

  Future<int> countLocalities({int? countyId, String? search}) async {
    final filters = _buildLocalityFilters(countyId: countyId, search: search);

    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT COUNT(*) AS total
        FROM rental.marketplace_localities AS l
        INNER JOIN rental.marketplace_counties AS c
          ON c.id = l.county_id
        ${filters.whereClause}
        '''),
      parameters: filters.parameters,
    );

    return result.first[0] as int;
  }

  // --------------------------------------------------
  // PROPERTY TYPES
  // --------------------------------------------------

  Future<List<PropertyType>> findPropertyTypes() async {
    final result = await Database.publicPool.execute('''
      SELECT
        id,
        name
      FROM rental.marketplace_property_types
      ORDER BY name ASC, id ASC
      ''');

    return result
        .map((row) => PropertyType.fromMap(row.toColumnMap()))
        .toList();
  }

  // --------------------------------------------------
  // AMENITIES
  // --------------------------------------------------

  Future<List<Amenity>> findAmenities() async {
    final result = await Database.publicPool.execute('''
      SELECT
        id,
        name
      FROM rental.marketplace_amenities
      ORDER BY name ASC, id ASC
      ''');

    return result.map((row) => Amenity.fromMap(row.toColumnMap())).toList();
  }
}
