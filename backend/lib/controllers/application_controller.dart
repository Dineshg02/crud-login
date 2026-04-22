import 'dart:convert';

import 'package:admin_dashboard_backend/services/application_service.dart';
import 'package:admin_dashboard_backend/utils/api_response.dart';
import 'package:shelf/shelf.dart';

class ApplicationController {
  ApplicationController(this._applicationService);

  final ApplicationService _applicationService;

  Future<Response> create(Request request) async {
    try {
      final userId = request.context['userId'] as int;
      final payload = await _parseBody(request);
      final validationMessage = _validatePayload(payload);

      if (validationMessage != null) {
        return ApiResponse.json(
          {'success': false, 'message': validationMessage},
          statusCode: 400,
        );
      }

      final application = await _applicationService.create(
        userId: userId,
        name: payload['name'].toString().trim(),
        email: payload['email'].toString().trim().toLowerCase(),
        phone: payload['phone'].toString().trim(),
        address: payload['address']?.toString().trim(),
        age: int.tryParse(payload['age'].toString()),
        dateOfBirth: payload['date_of_birth']?.toString().trim(),
      );

      return ApiResponse.json(
        {
          'success': true,
          'message': 'Application created successfully',
          'data': application.toJson(),
        },
        statusCode: 201,
      );
    } catch (e) {
      return ApiResponse.json(
        {'success': false, 'message': 'Error: $e'},
        statusCode: 400,
      );
    }
  }

  Future<Response> read(Request request) async {
    final userId = request.context['userId'] as int;
    final role = request.context['userRole'] as String?;

    final applications = await _applicationService.readAll(userId: userId, role: role);
    final totalApplications = await _applicationService.count(userId: userId, role: role);

    return ApiResponse.json(
      {
        'success': true,
        'data': applications.map((item) => item.toJson()).toList(),
        'summary': {
          'totalApplications': totalApplications,
        },
      },
    );
  }

  Future<Response> update(Request request, String id) async {
    try {
      final userId = request.context['userId'] as int;
      final role = request.context['userRole'] as String?;
      final applicationId = int.tryParse(id);
      
      if (applicationId == null) {
        return ApiResponse.json(
          {'success': false, 'message': 'Invalid application id'},
          statusCode: 400,
        );
      }

      final payload = await _parseBody(request);
      final validationMessage = _validatePayload(payload);

      if (validationMessage != null) {
        return ApiResponse.json(
          {'success': false, 'message': validationMessage},
          statusCode: 400,
        );
      }

      final updated = await _applicationService.update(
        id: applicationId,
        userId: userId,
        role: role,
        name: payload['name'].toString().trim(),
        email: payload['email'].toString().trim().toLowerCase(),
        phone: payload['phone'].toString().trim(),
        address: payload['address']?.toString().trim(),
        age: int.tryParse(payload['age'].toString()),
        dateOfBirth: payload['date_of_birth']?.toString().trim(),
      );

      if (updated == null) {
        return ApiResponse.json(
          {'success': false, 'message': 'Application not found'},
          statusCode: 404,
        );
      }

      return ApiResponse.json(
        {
          'success': true,
          'message': 'Application updated successfully',
          'data': updated.toJson(),
        },
      );
    } catch (e) {
      return ApiResponse.json(
        {'success': false, 'message': 'Error: $e'},
        statusCode: 403, // Forbidden if unauthorized
      );
    }
  }

  Future<Response> delete(Request request, String id) async {
    try {
      final userId = request.context['userId'] as int;
      final role = request.context['userRole'] as String?;
      final applicationId = int.tryParse(id);
      
      if (applicationId == null) {
        return ApiResponse.json(
          {'success': false, 'message': 'Invalid application id'},
          statusCode: 400,
        );
      }

      final deleted = await _applicationService.delete(applicationId, userId: userId, role: role);
      if (!deleted) {
        return ApiResponse.json(
          {'success': false, 'message': 'Application not found'},
          statusCode: 404,
        );
      }

      return ApiResponse.json(
        {'success': true, 'message': 'Application deleted successfully'},
      );
    } catch (e) {
      return ApiResponse.json(
        {'success': false, 'message': 'Error: $e'},
        statusCode: 403,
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

  String? _validatePayload(Map<String, dynamic> payload) {
    final name = (payload['name'] ?? '').toString().trim();
    final email = (payload['email'] ?? '').toString().trim();
    final phone = (payload['phone'] ?? '').toString().trim();
    final ageStr = (payload['age'] ?? '').toString().trim();
    final dobStr = (payload['date_of_birth'] ?? '').toString().trim();

    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    final phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');

    if (name.isEmpty || email.isEmpty || phone.isEmpty) {
      return 'Name, email, and phone are required';
    }
    if (!emailRegex.hasMatch(email)) {
      return 'Enter a valid email address';
    }
    if (!phoneRegex.hasMatch(phone)) {
      return 'Enter a valid phone number';
    }

    if (ageStr.isNotEmpty) {
      final age = int.tryParse(ageStr);
      if (age == null || age <= 10 || age >= 60) {
        return 'Age must be between 10 and 60';
      }

      if (dobStr.isNotEmpty) {
        try {
          final dob = DateTime.parse(dobStr);
          final now = DateTime.now();
          var calculatedAge = now.year - dob.year;
          if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
            calculatedAge--;
          }
          if (calculatedAge != age) {
            return 'Date of birth does not match age';
          }
        } catch (_) {
          return 'Invalid date of birth format';
        }
      }
    }
    return null;
  }
}
