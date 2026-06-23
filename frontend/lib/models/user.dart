class User {
  final String? id;
  final String firstname;
  final String lastname;
  final String? phone;
  final String email;
  final String? matricule;
  final String password;
  final String role;

  User({
    this.id,
    required this.firstname,
    required this.lastname,
    this.phone,
    required this.email,
    this.matricule,
    required this.password,
    this.role = 'client',
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'firstname': firstname,
      'lastname': lastname,
      'phone': phone,
      'email': email,
      'matricule': matricule,
      'password': password,
      'role': role,
    };

    if (id != null) {
      data['id'] = id;
    }

    return data;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString(),
      firstname: json['firstname'] ?? '',
      lastname: json['lastname'] ?? '',
      phone: json['phone'],
      email: json['email'] ?? '',
      matricule: json['matricule'],
      password: json['password'] ?? '',
      role: json['role'] ?? 'client',
    );
  }
}
