enum UserRole {
  superAdmin,
  admin,
  endUser,
}

class AppUser {
  final String uid;
  final String email;
  final UserRole role;
  final String? companyId; // The tenant partition boundary
  final String? companyName; 
  final bool isPremium;

  const AppUser({
    required this.uid,
    required this.email,
    this.role = UserRole.endUser,
    this.companyId,
    this.companyName,
    this.isPremium = false,
  });

  bool get isSuperAdmin => role == UserRole.superAdmin;
  bool get isAdmin => role == UserRole.admin || role == UserRole.superAdmin;

  factory AppUser.fromJson(Map<String, dynamic> json, String uid) {
    return AppUser(
      uid: uid,
      email: json['email'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.endUser,
      ),
      companyId: json['companyId'],
      companyName: json['companyName'],
      isPremium: json['isPremium'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'role': role.name,
      'companyId': companyId,
      'companyName': companyName,
      'isPremium': isPremium,
    };
  }
}
