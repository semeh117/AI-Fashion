class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.passwordHash,
    required this.displayName,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String passwordHash;
  final String displayName;
  final DateTime createdAt;

  AppUser copyWith({
    String? id,
    String? email,
    String? passwordHash,
    String? displayName,
    DateTime? createdAt,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'passwordHash': passwordHash,
      'displayName': displayName,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      passwordHash: json['passwordHash'] as String,
      displayName: json['displayName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

