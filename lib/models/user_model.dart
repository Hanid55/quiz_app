class UserModel {
  final int? id;
  final String name;
  final String username;
  final String password;
  final String role; // 'admin' or 'student'
  final String createdAt;

  UserModel({
    this.id,
    required this.name,
    required this.username,
    required this.password,
    required this.role,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      username: map['username'],
      password: map['password'],
      role: map['role'],
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'username': username,
      'password': password,
      'role': role,
      'created_at': createdAt,
    };
  }

  bool get isAdmin => role == 'admin';
}