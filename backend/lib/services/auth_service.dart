import 'package:admin_dashboard_backend/models/user_model.dart';
import 'package:admin_dashboard_backend/services/database_service.dart';
import 'package:bcrypt/bcrypt.dart';

class AuthService {
  AuthService(this._databaseService);

  final DatabaseService _databaseService;

  Future<bool> emailExists(String email) async {
    final connection = await _databaseService.connection;
    final result = await connection.execute(
      'SELECT id FROM users WHERE email = :email LIMIT 1',
      {'email': email},
    );

    return result.rows.isNotEmpty;
  }

  Future<UserModel?> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final connection = await _databaseService.connection;
    final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

    await connection.execute(
      '''
      INSERT INTO users (name, email, password)
      VALUES (:name, :email, :password)
      ''',
      {
        'name': name,
        'email': email,
        'password': hashedPassword,
      },
    );

    return findUserByEmail(email);
  }

  Future<UserModel?> findUserByEmail(String email) async {
    final connection = await _databaseService.connection;
    final result = await connection.execute(
      '''
      SELECT id, name, email, password, role
      FROM users
      WHERE email = :email
      LIMIT 1
      ''',
      {'email': email},
    );

    if (result.rows.isEmpty) {
      return null;
    }

    final row = result.rows.first.assoc();

    return UserModel(
      id: int.parse(row['id']!),
      name: row['name']!,
      email: row['email']!,
      password: row['password']!,
      role: row['role'] ?? 'user',
    );
  }

  bool verifyPassword({
    required String password,
    required String hashedPassword,
  }) {
    return BCrypt.checkpw(password, hashedPassword);
  }
}
