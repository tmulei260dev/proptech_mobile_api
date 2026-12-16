import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../database/database.dart';

Future<Response> readinessHandler(Request request) async {
  final ready = await Database.isReady();

  final data = {
    'status': ready ? 'ready' : 'unavailable',
    'service': 'proptech-mobile-api',
    'database': ready ? 'connected' : 'unavailable',
    'timestamp': DateTime.now().toUtc().toIso8601String(),
  };

  return Response(
    ready ? 200 : 503,
    body: jsonEncode(data),
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-store',
    },
  );
}
