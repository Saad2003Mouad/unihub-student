import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/device_service.dart';
import '../../../core/services/notification_service.dart';
import '../domain/auth_models.dart';

class AuthRepository {
  final ApiClient _api = ApiClient.instance;

  Future<LoginResult> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final device = await DeviceService.instance.getDeviceDetails();
    final fcmToken = NotificationService.instance.fcmToken;

    final data = await _api.post(
      ApiEndpoints.login,
      data: {
        'identifier': identifier.trim(),
        'email': identifier.trim(),
        'password': password,
        'mac_address': device.macAddress,
        'device_name': device.deviceName,
        'os_type': device.osType,
        'remember_me': rememberMe,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
      },
    );

    final map = Map<String, dynamic>.from(data as Map);
    final token = map['access_token']?.toString() ?? '';
    final requireChange = map['require_password_change'] == true;
    final userRaw = map['user'] as Map<String, dynamic>? ?? {};

    return LoginResult(
      accessToken: token,
      user: AuthUser.fromJson(userRaw),
      requirePasswordChange: requireChange,
      message: map['message']?.toString(),
    );
  }

  Future<AuthUser> me() async {
    final data = await _api.get(ApiEndpoints.me);
    return AuthUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> changePassword({
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _api.post(
      ApiEndpoints.changePassword,
      data: {
        'password': newPassword,
        'password_confirmation': confirmPassword,
      },
    );
  }

  Future<String?> forgotPassword({required String email}) async {
    final res = await _api.post(
      ApiEndpoints.forgotPassword,
      data: {'email': email.trim()},
    );
    if (res is Map) {
      return res['message']?.toString();
    }
    return null;
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.post(
      ApiEndpoints.resetPassword,
      data: {
        'email': email.trim(),
        'token': token.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiEndpoints.logout);
    } catch (_) {}
  }
}
