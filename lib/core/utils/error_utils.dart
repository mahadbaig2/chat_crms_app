import 'package:dio/dio.dart';

class ErrorUtils {
  ErrorUtils._();

  static String formatError(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timed out. Please check your internet.';
        case DioExceptionType.badResponse:
          final status = error.response?.statusCode;
          
          // Try to extract error message from body first for specific details
          final data = error.response?.data;
          if (data is Map && data.containsKey('detail')) {
            return data['detail'];
          } else if (data is Map && data.containsKey('message')) {
            return data['message'];
          }

          if (status == 401) {
            return 'Session expired. Please login again.';
          } else if (status == 403) {
            return 'You do not have permission to access this.';
          } else if (status == 404) {
            return 'Resource not found.';
          } else if (status != null && status >= 500) {
            return 'Server error. Please try again later.';
          }
          
          return 'Something went wrong (Error $status)';
        case DioExceptionType.cancel:
          return 'Request cancelled.';
        case DioExceptionType.connectionError:
          return 'Cannot connect to server. Please check your connection.';
        default:
          return 'An unexpected error occurred.';
      }
    }
    return error.toString();
  }
}
