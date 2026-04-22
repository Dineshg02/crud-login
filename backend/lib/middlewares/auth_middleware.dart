import 'package:admin_dashboard_backend/config/env.dart';
import 'package:admin_dashboard_backend/utils/api_response.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:shelf/shelf.dart';

Middleware authMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final authHeader = request.headers['authorization'];

      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return ApiResponse.json(
          {
            'success': false,
            'message': 'Missing or invalid authorization token',
          },
          statusCode: 401,
        );
      }

      final token = authHeader.substring(7).trim();

      try {
        final jwt = JWT.verify(token, SecretKey(Env.jwtSecret));
        final userId = jwt.payload['sub'];
        final email = jwt.payload['email'];
        final role = jwt.payload['role'];

        final enrichedRequest = request.change(
          context: {
            ...request.context,
            'userId': userId,
            'userEmail': email,
            'userRole': role,
          },
        );

        return innerHandler(enrichedRequest);
      } on JWTException {
        return ApiResponse.json(
          {
            'success': false,
            'message': 'Unauthorized access',
          },
          statusCode: 401,
        );
      }
    };
  };
}
