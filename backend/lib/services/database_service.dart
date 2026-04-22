import 'package:admin_dashboard_backend/config/env.dart';
import 'package:mysql_client/mysql_client.dart';

class DatabaseService {
  // Singleton pattern
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  MySQLConnection? _connection;

  Future<MySQLConnection> get connection async {
    if (_connection != null && _connection!.connected) {
      return _connection!;
    }

    try {
      print('Connecting to database at 127.0.0.1:${Env.port}...');
      _connection = await MySQLConnection.createConnection(
        host: '127.0.0.1',
        port: Env.port,
        userName: Env.user,
        password: Env.password,
        databaseName: Env.database,
        secure: false,
      );

      await _connection!.connect();
      print('Database connected successfully!');
      return _connection!;
    } catch (e) {
      _connection = null;
      print('Database connection failed: $e');
      rethrow;
    }
  }

  Future<void> close() async {
    if (_connection != null && _connection!.connected) {
      await _connection!.close();
      _connection = null;
    }
  }
}
