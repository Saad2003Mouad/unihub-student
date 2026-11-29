import 'package:dio/dio.dart';

/// استثناء موحد لجميع أخطاء الشبكة والخادم برسائل عربية واضحة.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  final bool isOutOfRange;
  final bool isNetworkUnreachable;
  final double? distance;
  final double? allowedDistance;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errorCode,
    this.isOutOfRange = false,
    this.isNetworkUnreachable = false,
    this.distance,
    this.allowedDistance,
  });

  factory ApiException.fromDioError(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final serverMessage = data['message']?.toString();
      final errorCode = data['error_code']?.toString();
      final isOutOfRange = data['is_out_of_range'] == true;
      final distance =
          (data['distance'] is num) ? (data['distance'] as num).toDouble() : null;
      final allowedDistance = (data['allowed_distance'] is num)
          ? (data['allowed_distance'] as num).toDouble()
          : null;

      if (data['errors'] is Map) {
        final errors = data['errors'] as Map;
        if (errors.isNotEmpty) {
          final firstVal = errors.values.first;
          if (firstVal is List && firstVal.isNotEmpty) {
            return ApiException(
              message: firstVal.first.toString(),
              statusCode: statusCode,
              errorCode: errorCode,
              isOutOfRange: isOutOfRange,
              distance: distance,
              allowedDistance: allowedDistance,
            );
          }
        }
      }

      if (serverMessage != null && serverMessage.trim().isNotEmpty) {
        return ApiException(
          message: serverMessage,
          statusCode: statusCode,
          errorCode: errorCode,
          isOutOfRange: isOutOfRange,
          distance: distance,
          allowedDistance: allowedDistance,
        );
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'انتهت مهلة الاتصال بالخادم، يرجى التحقق من شبكة الإنترنت.',
          statusCode: statusCode,
          isNetworkUnreachable: true,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'لا يوجد اتصال بالإنترنت أو تعذر الوصول إلى الخادم.',
          statusCode: statusCode,
          isNetworkUnreachable: true,
        );
      case DioExceptionType.badCertificate:
        return ApiException(
          message: 'فشل التحقق من شهادة الأمان SSL للخادم.',
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return ApiException(
          message: 'تم إلغاء الطلب.',
          statusCode: statusCode,
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
      default:
        if (statusCode == null) {
          return const ApiException(
            message: 'أنت غير متصل بالإنترنت حالياً.',
            isNetworkUnreachable: true,
          );
        }
        if (statusCode == 401) {
          return const ApiException(
            message: 'انتهت الجلسة أو بيانات الدخول غير صحيحة.',
            statusCode: 401,
          );
        }
        if (statusCode == 403) {
          return const ApiException(
            message: 'ليس لديك صلاحية تنفيذ هذا الإجراء.',
            statusCode: 403,
          );
        }
        if (statusCode == 404) {
          return const ApiException(
            message: 'الخدمة أو العنصر المطلوب غير موجود.',
            statusCode: 404,
          );
        }
        if (statusCode >= 500) {
          return ApiException(
            message: 'حدث خطأ مؤقت في الخادم ($statusCode). حاول مجدداً.',
            statusCode: statusCode,
          );
        }
        return ApiException(
          message: 'حدث خطأ غير متوقع في الاتصال بالخادم.',
          statusCode: statusCode,
        );
    }
  }

  @override
  String toString() => message;
}
