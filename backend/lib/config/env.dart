import 'dart:io';

class Env {
  Env._();

  static final Map<String, String> _env = _loadEnv();

  static Map<String, String> _loadEnv() {
    final env = <String, String>{};
    try {
      final file = File('.env');
      if (file.existsSync()) {
        final lines = file.readAsLinesSync();
        for (var line in lines) {
          line = line.trim();
          if (line.isEmpty || line.startsWith('#')) continue;
          final parts = line.split('=');
          if (parts.length >= 2) {
            final key = parts[0].trim();
            final value = parts.sublist(1).join('=').trim();
            env[key] = value;
          }
        }
      }
    } catch (e) {
      print('Warning: Could not load .env file: $e');
    }
    return env;
  }

  static String get host => _env['MYSQL_HOST'] ?? '127.0.0.1';
  static int get port => int.tryParse(_env['MYSQL_PORT'] ?? '3307') ?? 3307;
  static String get database =>
      _env['MYSQL_DATABASE'] ?? 'flutter_admin_dashboard';
  static String get user => _env['MYSQL_USER'] ?? 'root';
  static String get password => _env['MYSQL_PASSWORD'] ?? '';
  static String get jwtSecret =>
      _env['JWT_SECRET'] ?? 'super_secret_key_12345';
  static int get serverPort => int.tryParse(_env['PORT'] ?? '8080') ?? 8080;
}
