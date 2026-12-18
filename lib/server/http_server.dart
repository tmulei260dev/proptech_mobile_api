import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

/// Starts the PropTech HTTP server using the shared
/// HTTP transport configuration.
Future<HttpServer> startHttpServer(Handler handler, Object host, int port) {
  return shelf_io.serve(handler, host, port, poweredByHeader: null);
}
