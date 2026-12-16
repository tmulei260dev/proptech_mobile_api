import 'package:shelf/shelf_io.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/config/environment.dart';

Future<void> main(List<String> args) async {
  // Load application configuration.
  Environment.initialize();

  final environment = Environment.appEnvironment;
  final host = Environment.host;
  final port = Environment.port;

  // Create the application handler.
  final handler = createApp();

  // Start the HTTP server.
  final server = await serve(handler, host, port);

  print('PropTech Mobile API is running.');
  print('Environment: $environment');
  print(
    'Server address: '
    'http://${server.address.address}:${server.port}',
  );
}
