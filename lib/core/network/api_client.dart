import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import 'api_exception.dart';

/// عميل الشبكة الموحد لـ UniHub API باستخدام Dio.
class ApiClient {
  ApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.defaultBaseUrl,
        connectTimeout: const Duration(milliseconds: AppConstants.connectTimeoutMs),
        receiveTimeout: const Duration(milliseconds: AppConstants.receiveTimeoutMs),
        sendTimeout: const Duration(milliseconds: AppConstants.sendTimeoutMs),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
      ),
    );

    _dio.interceptors.addAll([
      _AuthInterceptor(_storage),
      _UnauthorizedInterceptor(_storage, () => onUnauthorized?.call()),
    ]);
  }

  static final ApiClient instance = ApiClient._();
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  void Function()? onUnauthorized;

  Dio get dio => _dio;

  String get currentBaseUrl => _dio.options.baseUrl;

  Future<void> initBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final custom = prefs.getString(AppConstants.keyServerUrl);
    if (custom != null && custom.trim().isNotEmpty) {
      if (custom.contains('test-unihub-api.vercel.app')) {
        await prefs.remove(AppConstants.keyServerUrl);
        _dio.options.baseUrl = AppConstants.defaultBaseUrl;
      } else {
        _dio.options.baseUrl = _normalizeApiUrl(custom);
      }
    }
  }

  Future<void> setCustomBaseUrl(String? rawUrl) async {
    final prefs = await SharedPreferences.getInstance();
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      await prefs.remove(AppConstants.keyServerUrl);
      _dio.options.baseUrl = AppConstants.defaultBaseUrl;
      return;
    }
    final normalized = _normalizeApiUrl(rawUrl);
    await prefs.setString(AppConstants.keyServerUrl, normalized);
    _dio.options.baseUrl = normalized;
  }

  static String _normalizeApiUrl(String raw) {
    var clean = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (!clean.endsWith('/api/v1')) {
      if (clean.endsWith('/api')) {
        clean = '$clean/v1';
      } else {
        clean = '$clean/api/v1';
      }
    }
    return clean;
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final res = await _dio.get(path, queryParameters: queryParameters);
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final res = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<dynamic> put(
    String path, {
    dynamic data,
  }) async {
    try {
      final res = await _dio.put(path, data: data);
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._storage);
  final FlutterSecureStorage _storage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.read(key: AppConstants.keyAuthToken);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

class _UnauthorizedInterceptor extends Interceptor {
  _UnauthorizedInterceptor(this._storage, this._onUnauthorized);
  final FlutterSecureStorage _storage;
  final void Function() _onUnauthorized;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final path = err.requestOptions.path;
    final isAuthEndpoint = path.contains('/auth/login') || path.contains('/auth/logout');
    if (err.response?.statusCode == 401 && !isAuthEndpoint) {
      await _storage.delete(key: AppConstants.keyAuthToken);
      await _storage.delete(key: AppConstants.keyRequirePasswordChange);
      _onUnauthorized();
    }
    handler.next(err);
  }
}
