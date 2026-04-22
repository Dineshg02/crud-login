import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  static const String _authTokenKey = 'auth_token';
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _token;
  String _userName = 'User';
  String _userEmail = '';
  String _userRole = 'user';

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;
  bool get isInitialized => _isInitialized;
  String? get token => _token;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userRole => _userRole;

  AuthProvider() {
    _loadToken();
  }

  void _applyUserData(Map<String, dynamic>? user) {
    if (user == null) return;

    _userName = (user['name'] ?? _userName).toString().trim().isNotEmpty
        ? user['name'].toString().trim()
        : _userName;
    _userEmail = (user['email'] ?? _userEmail).toString().trim();
    _userRole = (user['role'] ?? _userRole).toString().trim().isNotEmpty
        ? user['role'].toString().trim()
        : _userRole;
  }

  void _hydrateUserFromToken(String? token) {
    if (token == null || token.isEmpty) return;

    try {
      final parts = token.split('.');
      if (parts.length < 2) return;
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final jsonString = utf8.decode(base64Url.decode(normalized));
      final claims = jsonDecode(jsonString) as Map<String, dynamic>;

      _userEmail = (claims['email'] ?? _userEmail).toString().trim();
      _userRole = (claims['role'] ?? _userRole).toString().trim();

      if (_userName == 'User' && _userEmail.isNotEmpty) {
        final localPart = _userEmail.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
        _userName = localPart.isEmpty
            ? 'User'
            : localPart
                .split(' ')
                .where((part) => part.isNotEmpty)
                .map((part) => part[0].toUpperCase() + part.substring(1))
                .join(' ');
      }
    } catch (_) {
      // Keep existing fallback values if the token cannot be decoded.
    }
  }

  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_authTokenKey);
    _hydrateUserFromToken(_token);
    _isInitialized = true;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/auth/login', {
        'email': email,
        'password': password,
      });

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        _token = data['token'];
        _applyUserData(data['user'] as Map<String, dynamic>?);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_authTokenKey, _token!);
        _isLoading = false;
        notifyListeners();
        return data;
      } else {
        _isLoading = false;
        notifyListeners();
        return {'success': false, 'message': data['message'] ?? 'Login failed'};
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': 'An error occurred during login'};
    }
  }

  Future<Map<String, dynamic>> signup(String name, String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/auth/signup', {
        'name': name,
        'email': email,
        'password': password,
      });

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success'] == true) {
        _token = data['token'];
        _applyUserData(data['user'] as Map<String, dynamic>?);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_authTokenKey, _token!);
        _isLoading = false;
        notifyListeners();
        return data;
      } else {
        _isLoading = false;
        notifyListeners();
        return {'success': false, 'message': data['message'] ?? 'Signup failed'};
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': 'An error occurred during signup'};
    }
  }

  Future<void> logout() async {
    _token = null;
    _userName = 'User';
    _userEmail = '';
    _userRole = 'user';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authTokenKey);
    notifyListeners();
  }
}
