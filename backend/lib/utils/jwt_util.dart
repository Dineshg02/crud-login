import 'package:admin_dashboard_backend/config/env.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class JwtUtil {
  JwtUtil._();

  static String generateToken({
    required int userId,
    required String email,
    required String role,
  }) {
    final jwt = JWT(
      {
        'sub': userId,
        'email': email,
        'role': role,
      },
      issuer: 'admin_dashboard_backend',
    );

    return jwt.sign(
      SecretKey(Env.jwtSecret),
      expiresIn: const Duration(hours: 12),
    );
  }
}
