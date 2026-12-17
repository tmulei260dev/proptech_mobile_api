import 'package:postgres/postgres.dart';

import '../database/database.dart';
import '../models/listing.dart';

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

  Future<List<Listing>> findAll({
    required int limit,
    required int offset,
  }) async {
    final result = await Database.publicPool.execute(
      Sql.named('''
        SELECT $_columns
        FROM rental.marketplace_listings
        ORDER BY published_at DESC NULLS LAST, id DESC
        LIMIT @limit
        OFFSET @offset
      '''),
      parameters: {'limit': limit, 'offset': offset},
    );

    return result.map((row) => Listing.fromMap(row.toColumnMap())).toList();
  }

  Future<int> countAll() async {
    final result = await Database.publicPool.execute('''
      SELECT COUNT(*) AS total
      FROM rental.marketplace_listings
      ''');

    return result.first[0] as int;
  }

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
