import 'package:shelf/shelf_io.dart';

import 'package:proptech_mobile_api/app.dart';
import 'package:proptech_mobile_api/config/environment.dart';

Future<void> main(List<String> args) async {
  final handler = createApp();

  final server = await serve(handler, Environment.host, Environment.port);

  print('PropTech Mobile API is running.');
  print('Environment: ${Environment.appEnvironment}');
  print(
    'Server address: '
    'http://${server.address.address}:${server.port}',
  );
}
