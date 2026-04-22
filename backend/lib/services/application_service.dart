import 'package:admin_dashboard_backend/models/application_model.dart';
import 'package:admin_dashboard_backend/services/database_service.dart';

class ApplicationService {
  ApplicationService(this._databaseService);

  final DatabaseService _databaseService;

  Future<ApplicationModel> create({
    required String name,
    required String email,
    required String phone,
    required int userId,
    String? address,
    int? age,
    String? dateOfBirth,
  }) async {
    final connection = await _databaseService.connection;

    await connection.execute(
      '''
      INSERT INTO applications (name, email, phone, address, age, date_of_birth, user_id)
      VALUES (:name, :email, :phone, :address, :age, :date_of_birth, :user_id)
      ''',
      {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'age': age,
        'date_of_birth': dateOfBirth,
        'user_id': userId,
      },
    );

    final result = await connection.execute(
      '''
      SELECT id, name, email, phone, address, age, date_of_birth, user_id
      FROM applications
      ORDER BY id DESC
      LIMIT 1
      ''',
    );

    final row = result.rows.first.assoc();
    return ApplicationModel(
      id: int.parse(row['id']!),
      name: row['name']!,
      email: row['email']!,
      phone: row['phone']!,
      address: row['address'],
      age: row['age'] != null ? int.parse(row['age']!) : null,
      dateOfBirth: row['date_of_birth'],
    );
  }

  Future<List<ApplicationModel>> readAll({int? userId, String? role}) async {
    final connection = await _databaseService.connection;
    
    String query = 'SELECT id, name, email, phone, address, age, date_of_birth FROM applications';
    Map<String, dynamic> params = {};

    if (role != 'admin' && userId != null) {
      query += ' WHERE user_id = :user_id';
      params['user_id'] = userId;
    }

    query += ' ORDER BY created_at DESC, id DESC';

    final result = await connection.execute(query, params);

    return result.rows
        .map((row) => row.assoc())
        .map((data) => ApplicationModel(
            id: int.parse(data['id']!),
            name: data['name']!,
            email: data['email']!,
            phone: data['phone']!,
            address: data['address'],
            age: data['age'] != null ? int.parse(data['age']!) : null,
            dateOfBirth: data['date_of_birth'],
          ))
        .toList();
  }

  Future<ApplicationModel?> update({
    required int id,
    required String name,
    required String email,
    required String phone,
    required int userId,
    String? role,
    String? address,
    int? age,
    String? dateOfBirth,
  }) async {
    final connection = await _databaseService.connection;

    // Check ownership
    final existing = await connection.execute(
      'SELECT user_id FROM applications WHERE id = :id LIMIT 1',
      {'id': id},
    );

    if (existing.rows.isEmpty) return null;
    
    final ownerId = int.tryParse(existing.rows.first.assoc()['user_id'] ?? '');
    if (role != 'admin' && ownerId != userId) {
       throw Exception('Unauthorized to update this application');
    }

    await connection.execute(
      '''
      UPDATE applications
      SET name = :name, email = :email, phone = :phone, address = :address, age = :age, date_of_birth = :date_of_birth
      WHERE id = :id
      ''',
      {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'age': age,
        'date_of_birth': dateOfBirth,
      },
    );

    final result = await connection.execute(
      '''
      SELECT id, name, email, phone, address, age, date_of_birth
      FROM applications
      WHERE id = :id
      LIMIT 1
      ''',
      {'id': id},
    );

    final row = result.rows.first.assoc();
    return ApplicationModel(
      id: int.parse(row['id']!),
      name: row['name']!,
      email: row['email']!,
      phone: row['phone']!,
      address: row['address'],
      age: row['age'] != null ? int.parse(row['age']!) : null,
      dateOfBirth: row['date_of_birth'],
    );
  }

  Future<bool> delete(int id, {int? userId, String? role}) async {
    final connection = await _databaseService.connection;

    // Check ownership
    final existing = await connection.execute(
      'SELECT user_id FROM applications WHERE id = :id LIMIT 1',
      {'id': id},
    );

    if (existing.rows.isEmpty) return false;
    
    final ownerId = int.tryParse(existing.rows.first.assoc()['user_id'] ?? '');
    if (role != 'admin' && ownerId != userId) {
       throw Exception('Unauthorized to delete this application');
    }

    final result = await connection.execute(
      'DELETE FROM applications WHERE id = :id',
      {'id': id},
    );

    return result.affectedRows.toInt() > 0;
  }

  Future<int> count({int? userId, String? role}) async {
    final connection = await _databaseService.connection;
    String query = 'SELECT COUNT(*) AS total FROM applications';
    Map<String, dynamic> params = {};

    if (role != 'admin' && userId != null) {
      query += ' WHERE user_id = :user_id';
      params['user_id'] = userId;
    }

    final result = await connection.execute(query, params);
    final row = result.rows.first.assoc();
    return int.parse(row['total'] ?? '0');
  }
}
