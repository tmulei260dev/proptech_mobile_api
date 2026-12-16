import 'dart:io';

import 'package:proptech_mobile_api/config/environment.dart';
import 'package:proptech_mobile_api/database/database.dart';

Future<void> main() async {
  final stopwatch = Stopwatch()..start();

  try {
    print('');
    print('PropTech PostgreSQL Connection Test');
    print('-----------------------------------');

    Environment.initialize();

    print('Environment: ${Environment.appEnvironment}');
    print('Connecting to Neon PostgreSQL...');

    await Database.initialize();

    print('Database connection successful.');
    print('');

    final info = await Database.getConnectionInfo();

    print('Database: ${info['database_name']}');
    print('Database user: ${info['database_user']}');
    print('Database server time: ${info['server_time']}');

    final queryStopwatch = Stopwatch()..start();

    final total = await Database.countPublicListings();

    queryStopwatch.stop();

    print('');
    print('Public property listings: $total');
    print(
      'Listing count query duration: '
      '${queryStopwatch.elapsedMilliseconds} ms',
    );

    print('');
    print('All database connectivity checks passed.');
  } catch (error) {
    stderr.writeln('Database connectivity test failed.');
    stderr.writeln('Error type: ${error.runtimeType}');
    stderr.writeln(
      'Check your database configuration, '
      'network connection and database permissions.',
    );

    exitCode = 1;
  } finally {
    await Database.close();

    stopwatch.stop();

    print('');
    print('Database connection pool closed.');
    print(
      'Total execution time: '
      '${stopwatch.elapsedMilliseconds} ms',
    );
    print('');
  }
}
