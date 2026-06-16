import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import '../constants/api_constants.dart';
import '../constants/storage_constants.dart';

class DioClient {
  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Logger _logger = Logger();
  final VoidCallback? onSessionExpired;
  final Function(String)? onTokenRefreshed;

  Future<void>? _refreshFuture;

  DioClient(this._storage, {String? token, String? workspaceId, this.onSessionExpired, this.onTokenRefreshed})
      : _dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Dynamic headers from storage or parameters
          final storedToken = await _storage.read(key: StorageConstants.accessToken);
          final storedWsId = await _storage.read(key: StorageConstants.workspaceId);

          final effectiveToken = token ?? storedToken;
          final effectiveWsId = workspaceId ?? storedWsId;

          if (effectiveToken != null) {
            options.headers['Authorization'] = 'Bearer $effectiveToken';
          }
          if (effectiveWsId != null) {
            options.headers['X-Workspace-Id'] = effectiveWsId;
          }

          _logger.d('API Request: ${options.method} ${options.uri}');
          // Log keys except Authorization
          _logger.d('Headers: ${options.headers.keys.where((k) => k != 'Authorization')}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.d('API Response: ${response.statusCode} ${response.requestOptions.uri}');
          return handler.next(response);
        },
        onError: (DioException e, handler) async {
          _logger.e('API Error: ${e.response?.statusCode} ${e.requestOptions.uri}');
          if (e.response?.data != null) {
            _logger.e('Error Body: ${e.response?.data}');
          }

          if (e.response?.statusCode == 401) {
            // Check if it's already a refresh request or logout request - if so, don't try again
            if (e.requestOptions.path == ApiConstants.refresh || e.requestOptions.path == ApiConstants.logout) {
              _logger.e('Auth request failed with 401: ${e.requestOptions.path}');
              await _handleSessionExpired();
              return handler.next(e);
            }

            final refreshToken = await _storage.read(key: StorageConstants.refreshToken);
            if (refreshToken == null) {
              _logger.w('No refresh token available');
              await _handleSessionExpired();
              return handler.next(e);
            }

            try {
              // Wait for existing refresh if one is in progress
              if (_refreshFuture != null) {
                _logger.d('Waiting for ongoing token refresh...');
                await _refreshFuture;
              } else {
                _logger.d('Starting token refresh...');
                _refreshFuture = _refreshToken(refreshToken);
                try {
                  await _refreshFuture;
                } finally {
                  _refreshFuture = null;
                }
              }

              // After refresh, the new token should be in storage
              final newAccessToken = await _storage.read(key: StorageConstants.accessToken);
              if (newAccessToken == null) {
                _logger.e('Tokens missing after refresh');
                await _handleSessionExpired();
                return handler.next(e);
              }

              // Retry original request
              final options = e.requestOptions;
              options.headers['Authorization'] = 'Bearer $newAccessToken';
              
              _logger.d('Retrying request after refresh: ${options.uri}');
              final retryResponse = await _dio.fetch(options);
              return handler.resolve(retryResponse);
            } catch (refreshError) {
              _refreshFuture = null;
              _logger.e('Token refresh process failed: $refreshError');
              await _handleSessionExpired();
              return handler.next(e);
            }
          }
          return handler.next(e);
        },
      ),
    );
  }

  Future<void> _refreshToken(String refreshToken) async {
    try {
      final refreshDio = Dio(BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ));
      
      final response = await refreshDio.post(
        ApiConstants.refresh,
        data: {'refresh_token': refreshToken},
      ).timeout(const Duration(seconds: 15));

      final newAccessToken = response.data['access_token'];
      final newRefreshToken = response.data['refresh_token'];

      if (newAccessToken == null) {
        throw Exception('Token missing in refresh response');
      }

      await _storage.write(key: StorageConstants.accessToken, value: newAccessToken);
      if (newRefreshToken != null) {
        await _storage.write(key: StorageConstants.refreshToken, value: newRefreshToken);
      }
      
      _logger.d('Token refresh successful');
      
      // Notify about new token if callback provided
      if (onTokenRefreshed != null) {
        onTokenRefreshed!(newAccessToken);
      }
    } catch (e) {
      _logger.e('Failed to call refresh API: $e');
      rethrow;
    }
  }

  Future<void> _handleSessionExpired() async {
    _logger.w('Handling session expiry');
    await _storage.delete(key: StorageConstants.accessToken);
    await _storage.delete(key: StorageConstants.refreshToken);
    await _storage.delete(key: StorageConstants.workspaceId);
    
    if (onSessionExpired != null) {
      onSessionExpired!();
    }
  }

  Dio get dio => _dio;
}

