class AuthUser {
  final int userId;
  final String fullName;
  final String email;
  final String? phone;
  final String academicNumber;
  final int gender;
  final String? userTypeCode;
  final String? collegeName;
  final List<String> roleCodes;
  final List<String> permissions;

  const AuthUser({
    required this.userId,
    required this.fullName,
    required this.email,
    this.phone,
    required this.academicNumber,
    this.gender = 1,
    this.userTypeCode,
    this.collegeName,
    this.roleCodes = const [],
    this.permissions = const [],
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final inner = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final userMap = inner['user'] is Map<String, dynamic>
        ? inner['user'] as Map<String, dynamic>
        : inner;

    final userType = userMap['user_type'] as Map<String, dynamic>?;
    final college = userMap['college'] as Map<String, dynamic>?;

    return AuthUser(
      userId: (userMap['user_id'] as num?)?.toInt() ?? 0,
      fullName: userMap['full_name']?.toString() ?? 'طالب',
      email: userMap['email']?.toString() ?? '',
      phone: userMap['phone']?.toString(),
      academicNumber: userMap['academic_number']?.toString() ?? '',
      gender: (userMap['gender'] as num?)?.toInt() ?? 1,
      userTypeCode: userMap['user_type_code']?.toString() ??
          userType?['user_type_code']?.toString(),
      collegeName: college?['college_name']?.toString(),
      roleCodes: (userMap['role_codes'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      permissions: (userMap['permissions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'academic_number': academicNumber,
        'gender': gender,
        'user_type_code': userTypeCode,
        'college': collegeName != null ? {'college_name': collegeName} : null,
        'role_codes': roleCodes,
        'permissions': permissions,
      };
}

class LoginResult {
  final String accessToken;
  final AuthUser user;
  final bool requirePasswordChange;
  final String? message;

  const LoginResult({
    required this.accessToken,
    required this.user,
    this.requirePasswordChange = false,
    this.message,
  });
}
