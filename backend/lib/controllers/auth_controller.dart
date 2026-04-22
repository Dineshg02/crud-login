import 'dart:convert';

import 'package:admin_dashboard_backend/services/auth_service.dart';
import 'package:admin_dashboard_backend/utils/api_response.dart';
import 'package:admin_dashboard_backend/utils/jwt_util.dart';
import 'package:shelf/shelf.dart';

class AuthController {
  AuthController(this._authService);

  final AuthService _authService;

  Future<Response> signup(Request request) async {
    try {
      final payload = await _parseBody(request);
      final name = (payload['name'] ?? '').toString().trim();
      final email = (payload['email'] ?? '').toString().trim().toLowerCase();
      final password = (payload['password'] ?? '').toString();

      final validationError = _validateCredentials(
        email: email,
        password: password,
      );
      if (validationError != null) {
        return ApiResponse.json(
          {
            'success': false,
            'message': validationError,
          },
          statusCode: 400,
        );
      }

      final alreadyExists = await _authService.emailExists(email);
      if (alreadyExists) {
        return ApiResponse.json(
          {
            'success': false,
            'message': 'Email already exists',
          },
          statusCode: 409,
        );
      }

      final user = await _authService.createUser(
        name: name,
        email: email,
        password: password,
      );

      if (user == null) {
        return ApiResponse.json(
          {
            'success': false,
            'message': 'Unable to create user',
          },
          statusCode: 500,
        );
      }

      final token = JwtUtil.generateToken(
        userId: user.id,
        email: user.email,
        role: user.role,
      );

      return ApiResponse.json(
        {
          'success': true,
          'message': 'Account created successfully',
          'token': token,
          'user': {
            'id': user.id,
            'name': user.name,
            'email': user.email,
            'role': user.role,
          },
        },
        statusCode: 201,
      );
    } catch (e) {
      print('Signup Error: $e');
      return ApiResponse.json(
        {
          'success': false,
          'message': 'Error: $e',
        },
        statusCode: 400,
      );
    }
  }

  Future<Response> login(Request request) async {
    try {
      final payload = await _parseBody(request);
      final email = (payload['email'] ?? '').toString().trim().toLowerCase();
      final password = (payload['password'] ?? '').toString();

      final validationError = _validateCredentials(
        email: email,
        password: password,
      );
      if (validationError != null) {
        return ApiResponse.json(
          {
            'success': false,
            'message': validationError,
          },
          statusCode: 400,
        );
      }

      final user = await _authService.findUserByEmail(email);
      if (user == null ||
          !_authService.verifyPassword(
            password: password,
            hashedPassword: user.password,
          )) {
        return ApiResponse.json(
          {
            'success': false,
            'message': 'Invalid email or password',
          },
          statusCode: 401,
        );
      }

      final token = JwtUtil.generateToken(
        userId: user.id,
        email: user.email,
        role: user.role,
      );

      return ApiResponse.json(
        {
          'success': true,
          'message': 'Login successful',
          'token': token,
          'user': {
            'id': user.id,
            'name': user.name,
            'email': user.email,
            'role': user.role,
          },
        },
      );
    } catch (e) {
      print('Login Error: $e');
      return ApiResponse.json(
        {
          'success': false,
          'message': 'Error: $e',
        },
        statusCode: 400,
      );
    }
  }

  Future<Map<String, dynamic>> _parseBody(Request request) async {
    final body = await request.readAsString();
    if (body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    return jsonDecode(body) as Map<String, dynamic>;
  }

  String? _validateCredentials({
    required String email,
    required String password,
  }) {
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

    if (email.isEmpty || password.isEmpty) {
      return 'Email and password are required';
    }

    if (!emailRegex.hasMatch(email)) {
      return 'Enter a valid email address';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }
}
