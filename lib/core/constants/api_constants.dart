import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  // For Chrome/Web testing: http://localhost:4000
  // For Android Emulator: http://10.0.2.2:4000
  // For Production/VPS: http://192.168.50.91:4000
  
  static String get baseUrl {
    if (kIsWeb) {
      // Use the VPS IP for web demo to ensure consistency
      return 'http://192.168.50.91:4000';
    } else {
      // Default to VPS IP for mobile as well
      return 'http://192.168.50.91:4000';
    }
  }

  static String get wsUrl => baseUrl;
  static String get wsPath => '/ws';

  // Auth Endpoints
  static const String otpRequest = '/auth/otp/request';
  static const String otpVerify = '/auth/otp/verify';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/me';

  // Conversations Endpoints
  static const String conversations = '/conversations';
  static const String directConversation = '/conversations/direct';
  static const String groupConversation = '/conversations/group';

  // Messages Endpoints
  static const String messages = '/conversations/{id}/messages';
  static const String messageDetails = '/messages/{id}/details';
  static const String markRead = '/conversations/{id}/read';
  static const String searchMessages = '/search/messages';
  static const String conversationMessageSearch = '/conversations/{id}/messages/search';

  // Media Endpoints
  static const String uploadFiles = '/media/files';
  static const String uploadVoice = '/media/voice';

  // Workspace Endpoints
  static const String workspaceMembers = '/workspaces/members';

  // Push notification device registration
  static const String registerDevice = '/devices/register';
}
