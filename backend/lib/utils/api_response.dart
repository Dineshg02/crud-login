import 'dart:convert';

import 'package:shelf/shelf.dart';

class ApiResponse {
  ApiResponse._();

  static Response json(
    Map<String, dynamic> body, {
    int statusCode = 200,
  }) {
    return Response(
      statusCode,
      body: jsonEncode(body),
      headers: const {'content-type': 'application/json'},
    );
  }
}

