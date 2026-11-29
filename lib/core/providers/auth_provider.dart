import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/auth_models.dart';
import '../constants/app_constants.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../services/notification_service.dart';

enum AuthStatus { initializing, unauthenticated, mustChangePassword, authenticated }

class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final String? pendingIdentifier;
  final String? enforcementMessage;
  final bool isOfflineSession;

  const AuthState({
    this.status = AuthStatus.initializing,
    this.user,
    this.pendingIdentifier,
    this.enforcementMessage,
    this.isOfflineSession = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    String? pendingIdentifier,
    String? enforcementMessage,
    bool? isOfflineSession,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      pendingIdentifier: pendingIdentifier ?? this.pendingIdentifier,
      enforcementMessage: enforcementMessage ?? this.enforcementMessage,
      isOfflineSession: isOfflineSession ?? this.isOfflineSession,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    ApiClient.instance.onUnauthorized = handleUnauthorized;
    bootstrap();
  }

  final AuthRepository _repo = AuthRepository();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> bootstrap() async {
    final token = await _storage.read(key: AppConstants.keyAuthToken);
    final mustChange =
        (await _storage.read(key: AppConstants.keyRequirePasswordChange)) == 'true';

    final cachedUser = await _loadBestCachedUser();
    final savedId = await _storage.read(key: AppConstants.keySavedIdentifier);

    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    if (mustChange) {
      state = AuthState(
        status: AuthStatus.mustChangePassword,
        user: cachedUser,
        pendingIdentifier: savedId ?? cachedUser?.email ?? cachedUser?.academicNumber,
      );
      return;
    }

    // في حال وجود بيانات مخزنة، نفتح الواجهة فوراً ثم نتحقق من الجلسة في الخلفية لسرعة الاستجابة
    if (cachedUser != null) {
      state = AuthState(
        status: AuthStatus.authenticated,
        user: cachedUser,
        isOfflineSession: true,
      );
    }

    try {
      final freshUser = await _repo.me();
      await _persistUserBackup(freshUser, savedId);
      state = AuthState(
        status: AuthStatus.authenticated,
        user: freshUser,
        isOfflineSession: false,
      );
      await NotificationService.instance.syncFcmTokenWithServer();
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable && cachedUser != null) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: cachedUser,
          isOfflineSession: true,
        );
      } else {
        final afterToken = await _storage.read(key: AppConstants.keyAuthToken);
        if (afterToken == null || afterToken.isEmpty) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        } else if (cachedUser == null) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        }
      }
    } catch (_) {
      if (cachedUser == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    }
  }

  Future<AuthUser?> _loadBestCachedUser() async {
    final raw = await _storage.read(key: AppConstants.keyUserJson) ??
        await _storage.read(key: AppConstants.keyOfflineBackupUser);
    if (raw != null && raw.isNotEmpty) {
      try {
        return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    final backup = prefs.getString(AppConstants.keyOfflineBackupUser);
    if (backup != null && backup.isNotEmpty) {
      try {
        return AuthUser.fromJson(jsonDecode(backup) as Map<String, dynamic>);
      } catch (_) {}
    }
    return null;
  }

  Future<void> _persistUserBackup(AuthUser user, String? identifier) async {
    final jsonStr = jsonEncode(user.toJson());
    await _storage.write(key: AppConstants.keyUserJson, value: jsonStr);
    await _storage.write(key: AppConstants.keyOfflineBackupUser, value: jsonStr);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyOfflineBackupUser, jsonStr);
    if (identifier != null && identifier.trim().isNotEmpty) {
      await prefs.setString(AppConstants.keyOfflineBackupIdentifier, identifier.trim());
    }
  }

  Future<bool> hasOfflineBackup() async {
    final u = await _loadBestCachedUser();
    return u != null;
  }

  Future<AuthUser?> getOfflineBackupUser() => _loadBestCachedUser();

  Future<void> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final result = await _repo.login(
      identifier: identifier,
      password: password,
      rememberMe: rememberMe,
    );

    await _storage.write(key: AppConstants.keyAuthToken, value: result.accessToken);
    await _storage.write(key: AppConstants.keySavedIdentifier, value: identifier.trim());
    await _persistUserBackup(result.user, identifier.trim());

    if (result.requirePasswordChange) {
      await _storage.write(key: AppConstants.keyRequirePasswordChange, value: 'true');
      state = AuthState(
        status: AuthStatus.mustChangePassword,
        user: result.user,
        pendingIdentifier: identifier.trim(),
        enforcementMessage: result.message,
      );
      return;
    }

    await _storage.delete(key: AppConstants.keyRequirePasswordChange);
    await _storage.write(key: AppConstants.keySavedPasswordForBio, value: password);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keySavedIdentifier, identifier.trim());

    state = AuthState(
      status: AuthStatus.authenticated,
      user: result.user,
      isOfflineSession: false,
    );
    await NotificationService.instance.syncFcmTokenWithServer();
  }

  /// الدخول بدون إنترنت عبر البيانات المخزنة مسبقاً على هذا الهاتف.
  /// يتحقق من كلمة المرور المحفوظة حتى لو لم يوجد إنترنت.
  Future<void> loginOffline({
    String? typedIdentifier,
    required String typedPassword,
  }) async {
    final backupUser = await _loadBestCachedUser();
    if (backupUser == null) {
      throw const ApiException(
        message:
            'لا توجد بيانات محفوظة على هذا الجهاز بعد. يرجى تسجيل الدخول بالإنترنت لأول مرة لمزامنة حسابك، وبعدها يمكنك الدخول والتصفح بدون إنترنت في أي وقت.',
      );
    }

    // ── 1. التحقق من رقم القيد / البريد الإلكتروني ──────────────────────
    final clean = (typedIdentifier ?? '').trim().toLowerCase();
    if (clean.isEmpty) {
      throw const ApiException(
        message: 'يرجى إدخال رقم القيد أو البريد الجامعي للتحقق من هويتك.',
      );
    }

    final matchesEmail = backupUser.email.trim().toLowerCase() == clean;
    final matchesAcademic = backupUser.academicNumber.trim().toLowerCase() == clean;
    final prefs = await SharedPreferences.getInstance();
    final savedId =
        (prefs.getString(AppConstants.keyOfflineBackupIdentifier) ?? '').trim().toLowerCase();
    final matchesSavedId = savedId.isNotEmpty && savedId == clean;

    if (!matchesEmail && !matchesAcademic && !matchesSavedId) {
      throw ApiException(
        message:
            'البيانات المحفوظة حالياً تخص رقم القيد (${backupUser.academicNumber}). يمكنك الدخول بدون إنترنت بهذا الحساب أو الاتصال بالإنترنت للدخول بحساب آخر.',
      );
    }

    // ── 2. التحقق من كلمة المرور ──────────────────────────────────────────
    final savedPassword =
        await _storage.read(key: AppConstants.keySavedPasswordForBio) ?? '';
    if (savedPassword.isEmpty) {
      throw const ApiException(
        message:
            'لا توجد كلمة مرور محفوظة على هذا الجهاز. يرجى تسجيل الدخول بالإنترنت مرة واحدة لتفعيل الوضع غير المتصل.',
      );
    }
    if (typedPassword.isEmpty || typedPassword != savedPassword) {
      throw const ApiException(
        message: 'كلمة المرور غير صحيحة. تأكد من إدخال كلمة المرور الصحيحة للحساب المحفوظ.',
      );
    }

    await _storage.write(
      key: AppConstants.keyUserJson,
      value: jsonEncode(backupUser.toJson()),
    );

    state = AuthState(
      status: AuthStatus.authenticated,
      user: backupUser,
      isOfflineSession: true,
    );
  }

  /// تحديث الجلسة تلقائياً في الخلفية عند عودة الإنترنت بعد دخول Offline.
  Future<void> refreshSessionWhenOnline() async {
    if (state.status != AuthStatus.authenticated) return;
    final token = await _storage.read(key: AppConstants.keyAuthToken);
    if (token != null && token.isNotEmpty) {
      try {
        final fresh = await _repo.me();
        await _persistUserBackup(fresh, null);
        state = state.copyWith(user: fresh, isOfflineSession: false);
        await NotificationService.instance.syncFcmTokenWithServer();
        return;
      } catch (_) {}
    }

    // في حال احتجنا إعادة توثيق صامتة بالتوكن المخزن بعد تسجيل خروج محلي
    final id = await _storage.read(key: AppConstants.keySavedIdentifier);
    final pwd = await _storage.read(key: AppConstants.keySavedPasswordForBio);
    if (id != null && id.isNotEmpty && pwd != null && pwd.isNotEmpty) {
      try {
        final res = await _repo.login(identifier: id, password: pwd, rememberMe: true);
        if (!res.requirePasswordChange) {
          await _storage.write(key: AppConstants.keyAuthToken, value: res.accessToken);
          await _persistUserBackup(res.user, id);
          state = state.copyWith(user: res.user, isOfflineSession: false);
        }
      } catch (_) {}
    }
  }

  Future<void> completePasswordChange({
    required String newPassword,
    required String confirmPassword,
    required bool isForcedFlow,
  }) async {
    await _repo.changePassword(
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );

    await _storage.delete(key: AppConstants.keyRequirePasswordChange);
    await _storage.write(key: AppConstants.keySavedPasswordForBio, value: newPassword);

    if (isForcedFlow) {
      final identifier = state.pendingIdentifier ??
          await _storage.read(key: AppConstants.keySavedIdentifier) ??
          state.user?.academicNumber ??
          state.user?.email ??
          '';

      if (identifier.isNotEmpty) {
        try {
          final reLogin = await _repo.login(
            identifier: identifier,
            password: newPassword,
            rememberMe: true,
          );
          await _storage.write(
            key: AppConstants.keyAuthToken,
            value: reLogin.accessToken,
          );
          await _persistUserBackup(reLogin.user, identifier);
          state = AuthState(
            status: AuthStatus.authenticated,
            user: reLogin.user,
            isOfflineSession: false,
          );
          await NotificationService.instance.syncFcmTokenWithServer();
          return;
        } catch (e) {
          if (!e.toString().contains('الاتصال')) {
            rethrow;
          }
        }
      }

      try {
        final freshUser = await _repo.me();
        await _persistUserBackup(freshUser, identifier);
        state = AuthState(
          status: AuthStatus.authenticated,
          user: freshUser,
          isOfflineSession: false,
        );
        await NotificationService.instance.syncFcmTokenWithServer();
      } catch (_) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: state.user,
          isOfflineSession: false,
        );
      }
    }
  }

  Future<bool> loginWithSavedBiometrics() async {
    final savedId = await _storage.read(key: AppConstants.keySavedIdentifier);
    final savedPwd = await _storage.read(key: AppConstants.keySavedPasswordForBio);
    if (savedId == null || savedId.isEmpty || savedPwd == null || savedPwd.isEmpty) {
      return false;
    }
    try {
      await login(identifier: savedId, password: savedPwd, rememberMe: true);
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable && await hasOfflineBackup()) {
        // البيومترية تتحقق من الهوية محلياً — الكلمة محفوظة ونمررها للتحقق
        final savedPwd =
            await _storage.read(key: AppConstants.keySavedPasswordForBio) ?? '';
        await loginOffline(
          typedIdentifier: savedId,
          typedPassword: savedPwd,
        );
      } else {
        rethrow;
      }
    }
    return true;
  }

  Future<bool> hasSavedBiometricCredentials() async {
    final savedId = await _storage.read(key: AppConstants.keySavedIdentifier);
    final savedPwd = await _storage.read(key: AppConstants.keySavedPasswordForBio);
    return (savedId?.isNotEmpty ?? false) && (savedPwd?.isNotEmpty ?? false);
  }

  Future<void> logout() async {
    await _repo.logout();
    await _clearSessionKeepOfflineBackup();
  }

  void handleUnauthorized() {
    _clearSessionKeepOfflineBackup();
  }

  Future<void> _clearSessionKeepOfflineBackup() async {
    await _storage.delete(key: AppConstants.keyAuthToken);
    await _storage.delete(key: AppConstants.keyRequirePasswordChange);
    await _storage.delete(key: AppConstants.keyUserJson);
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);
