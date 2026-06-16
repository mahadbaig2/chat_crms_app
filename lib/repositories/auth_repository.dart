import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/user.dart';

class AuthRepository {
  final Dio _dio;

  AuthRepository(this._dio);

  Future<Map<String, dynamic>> requestOtp(String email) async {
    final response = await _dio.post(
      ApiConstants.otpRequest,
      data: {'email': email},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> verifyOtp(String requestId, String code) async {
    final response = await _dio.post(
      ApiConstants.otpVerify,
      data: {
        'request_id': requestId,
        'code': code,
      },
    );
    return response.data;
  }

  Future<User> getMe() async {
    final response = await _dio.get(ApiConstants.me);
    return User.fromJson(response.data);
  }

  Future<void> logout() async {
    await _dio.post(ApiConstants.logout);
  }

  Future<List<User>> getWorkspaceMembers({String? search, int limit = 30}) async {
    final response = await _dio.get(
      ApiConstants.workspaceMembers,
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        'limit': limit,
      },
    );
    final List items = response.data['items'];
    return items.map((json) => User.fromJson(json)).toList();
  }
}
