class CentralLoginResponse {
  final String accessToken;
  final DateTime expiresAt;
  final CentralUser user;
  final String? loginTicket;

  CentralLoginResponse({
    required this.accessToken,
    required this.expiresAt,
    required this.user,
    this.loginTicket,
  });

  factory CentralLoginResponse.fromJson(Map<String, dynamic> json) {
    return CentralLoginResponse(
      accessToken: json['accessToken'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      user: CentralUser.fromJson(json['user'] as Map<String, dynamic>),
      loginTicket: json['loginTicket'] as String?,
    );
  }
}

class CentralUser {
  final String id;
  final String email;
  final String name;
  final bool isAdmin;
  final String? adminRole;
  final String status;
  final String? phoneNumber;

  CentralUser({
    required this.id,
    required this.email,
    required this.name,
    required this.isAdmin,
    required this.status,
    this.phoneNumber,
    this.adminRole,
  });

  factory CentralUser.fromJson(Map<String, dynamic> json) {
    return CentralUser(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      isAdmin: json['isAdmin'] as bool? ?? false,
      adminRole: json['adminRole'] as String?,
      status: json['status'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String?,
    );
  }
}
