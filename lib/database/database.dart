import 'package:postgres/postgres.dart';

import '../config/environment.dart';

class Database {
  Database._();

  static Pool? _publicPool;

  // Initialize the public database connection pool.
  static Future<void> initialize() async {
    if (_publicPool != null) {
      return;
    }

    final uri = Uri.parse(Environment.databasePublicUrl);

    if (uri.scheme != 'postgresql' && uri.scheme != 'postgres') {
      throw FormatException('Invalid PostgreSQL connection URL.');
    }

    final userInfo = uri.userInfo.split(':');

    if (userInfo.length != 2 ||
        uri.host.isEmpty ||
        uri.pathSegments.length != 1) {
      throw FormatException('Invalid PostgreSQL connection configuration.');
    }

    final username = Uri.decodeComponent(userInfo[0]);
    final password = Uri.decodeComponent(userInfo[1]);
    final databaseName = uri.pathSegments.first;

    if (username != 'proptech_mobile_public_login' ||
        databaseName != 'proptech_db' ||
        password.isEmpty) {
      throw StateError('Unexpected public database configuration.');
    }

    final pool = Pool.withEndpoints(
      [
        Endpoint(
          host: uri.host,
          port: uri.hasPort ? uri.port : 5432,
          database: databaseName,
          username: username,
          password: password,
        ),
      ],
      settings: PoolSettings(
        maxConnectionCount: 5,
        connectTimeout: const Duration(seconds: 15),
        sslMode: SslMode.verifyFull,
      ),
    );

    try {
      // Verify that the database is reachable.
      final result = await pool.execute(
        'SELECT current_database(), current_user',
      );

      final row = result.first;

      if (row[0] != databaseName || row[1] != username) {
        throw StateError('Unexpected database connection identity.');
      }

      _publicPool = pool;
    } catch (_) {
      await pool.close();
      rethrow;
    }
  }

  // Access the initialized public connection pool.
  static Pool get publicPool {
    final pool = _publicPool;

    if (pool == null) {
      throw StateError('Database has not been initialized.');
    }

    return pool;
  }

  // Retrieve basic database connection information.
  static Future<Map<String, dynamic>> getConnectionInfo() async {
    final result = await publicPool.execute('''
      SELECT
        current_database() AS database_name,
        current_user AS database_user,
        current_timestamp AS server_time
    ''');

    return result.first.toColumnMap();
  }

  // Count publicly available property listings.
  static Future<int> countPublicListings() async {
    final result = await publicPool.execute('''
      SELECT COUNT(*) AS total
      FROM rental.marketplace_listings
    ''');

    return result.first[0] as int;
  }

  // Close the connection pool.
  static Future<void> close() async {
    final pool = _publicPool;

    if (pool != null) {
      _publicPool = null;
      await pool.close();
    }
  }

  // Verify that PostgreSQL can respond to queries.
  static Future<bool> isReady() async {
    try {
      final result = await publicPool
          .execute('SELECT 1 AS ready')
          .timeout(const Duration(seconds: 5));

      return result.isNotEmpty && result.first[0] == 1;
    } catch (_) {
      return false;
    }
  }
}
