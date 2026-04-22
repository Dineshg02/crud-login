class ApplicationModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String? address;
  final int? age;
  final String? dateOfBirth;

  ApplicationModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.address,
    this.age,
    this.dateOfBirth,
  });

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    return ApplicationModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      address: json['address'],
      age: json['age'],
      dateOfBirth: json['date_of_birth'],
    );
  }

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
