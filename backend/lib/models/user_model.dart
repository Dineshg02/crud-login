class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.role = 'user',
  });

  final int id;
  final String name;
  final String email;
  final String password;
  final String role;
}
