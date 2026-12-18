import 'dart:io';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/config/environment.dart';
import 'package:proptech_mobile_api/database/database.dart';
import 'package:proptech_mobile_api/server/http_server.dart';

Future<void> main(List<String> args) async {
  HttpServer? server;

  try {
    // Load application configuration.
    Environment.initialize();

    final environment = Environment.appEnvironment;
    final host = Environment.host;
    final port = Environment.port;

    print('Initializing PropTech Mobile API...');
    print('Environment: $environment');

    // Initialize the database connection pool.
    print('Connecting to Neon PostgreSQL...');

    await Database.initialize();

    print('Database connection pool initialized.');

    // Create the application.
    final handler = createApp();

    // Start the HTTP server using the shared configuration.
    final runningServer = await startHttpServer(handler, host, port);

    server = runningServer;

    print('');
    print('PropTech Mobile API is running.');
    print(
      'Server address: '
      'http://${runningServer.address.address}:'
      '${runningServer.port}',
    );

    // Wait for a shutdown signal.
    await ProcessSignal.sigint.watch().first;

    print('');
    print('Shutdown signal received.');
  } catch (error) {
    stderr.writeln('PropTech server encountered an error.');
    stderr.writeln('Error type: ${error.runtimeType}');

    exitCode = 1;
  } finally {
    print('Stopping HTTP server...');

    try {
      if (server != null) {
        await server.close();
      }
    } finally {
      print('Closing database connection pool...');

      await Database.close();

      print('PropTech Mobile API stopped.');
    }
  }
}
