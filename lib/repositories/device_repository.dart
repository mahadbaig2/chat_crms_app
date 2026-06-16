import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../core/constants/api_constants.dart';

class DeviceRepository {
  final Dio _dio;

  DeviceRepository(this._dio);

  static String get platform {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    return 'android';
  }

  Future<void> registerPushToken(String pushToken, {String? deviceId, String? appVersion}) async {
    await _dio.post(
      ApiConstants.registerDevice,
      data: {
        'platform': platform,
        'push_token': pushToken,
        if (deviceId != null) 'device_id': deviceId,
        if (appVersion != null) 'app_version': appVersion,
      },
    );
  }

  Future<void> unregisterPushToken(String pushToken) async {
    await _dio.delete(
      ApiConstants.registerDevice,
      data: {'push_token': pushToken},
    );
  }
}
