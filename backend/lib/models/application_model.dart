class ApplicationModel {
  const ApplicationModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.address,
    this.age,
    this.dateOfBirth,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String? address;
  final int? age;
  final String? dateOfBirth;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'age': age,
      'date_of_birth': dateOfBirth,
    };
  }
}
