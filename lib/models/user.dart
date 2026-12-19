class UserRegistration {
  const UserRegistration({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  Map<String, Object?> toJson() => {
    'name': name,
    'email': email,
    'password': password,
  };
}

class UserResponse {
  const UserResponse({
    required this.id,
    required this.email,
    required this.name,
    required this.isActive,
    required this.isAdmin,
    this.createdAt,
    this.updatedAt,
    this.hasPassword = false,
  });

  final String id;
  final String email;
  final String name;
  final bool isActive;
  final bool isAdmin;
  final String? createdAt;
  final String? updatedAt;
  final bool hasPassword;

  factory UserResponse.fromJson(Map<String, dynamic> json) => UserResponse(
    id: json['id'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    isActive: json['is_active'] as bool,
    isAdmin: json['is_admin'] as bool,
    createdAt: json['created_at'] as String?,
    updatedAt: json['updated_at'] as String?,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'is_active': isActive,
    'is_admin': isAdmin,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}
