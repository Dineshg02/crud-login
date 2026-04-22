import 'dart:io';

import 'package:admin_dashboard_backend/config/env.dart';
import 'package:admin_dashboard_backend/middlewares/cors_middleware.dart';
import 'package:admin_dashboard_backend/routes/app_router.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main() async {
  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsMiddleware())
      .addHandler(AppRouter().router.call);

  final server = await io.serve(
    handler,
    InternetAddress.anyIPv4,
    Env.serverPort,
  );

  print(
    'Shelf server listening on http://${server.address.address}:${server.port}',
  );
}
