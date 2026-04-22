import 'package:mysql_client/mysql_client.dart';
import 'dart:io';

void main() async {
  print('--- Database Diagnostic Tool ---');
  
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
          env[parts[0].trim()] = parts.sublist(1).join('=').trim();
        }
      }
    }
  } catch (e) {
    print('Error loading .env: $e');
  }

  final host = env['MYSQL_HOST'] ?? '127.0.0.1';
  final port = int.tryParse(env['MYSQL_PORT'] ?? '3307') ?? 3307;
  final user = env['MYSQL_USER'] ?? 'root';
  final password = env['MYSQL_PASSWORD'] ?? '';
  final db = env['MYSQL_DATABASE'] ?? 'flutter_admin_dashboard';

  print('Attempting to connect to $host:$port as $user...');
  
  try {
    final conn = await MySQLConnection.createConnection(
      host: host == 'localhost' ? '127.0.0.1' : host,
      port: port,
      userName: user,
      password: password,
      databaseName: db,
      secure: false,
    );

    await conn.connect();
    print('✅ SUCCESS: Connected to database!');
    await conn.close();
  } catch (e) {
    print('❌ FAILED: Could not connect to database.');
    print('Error: $e');
    print('\nSuggestions:');
    print('1. Ensure XAMPP/MySQL is running.');
    print('2. Check if port $port is correct (Standard is 3306, you are using 3307).');
    print('3. Verify that user "$user" has access to "$db".');
  }
}
