import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/conversation.dart';

class ConversationRepository {
  final Dio _dio;

  ConversationRepository(this._dio);

  Future<List<Conversation>> getConversations({String? cursor}) async {
    final response = await _dio.get(
      ApiConstants.conversations,
      queryParameters: cursor != null ? {'cursor': cursor} : null,
    );
    
    final List items = response.data['items'];
    return items.map((json) => Conversation.fromJson(json)).toList();
  }

  Future<Conversation> getDirectConversation(String peerUserId) async {
    final response = await _dio.post(
      ApiConstants.directConversation,
      data: {'peer_user_id': peerUserId},
    );
    return Conversation.fromJson(response.data);
  }

  Future<Conversation> createGroupConversation(String title, List<String> memberUserIds) async {
    final response = await _dio.post(
      ApiConstants.groupConversation,
      data: {
        'title': title,
        'member_user_ids': memberUserIds,
      },
    );
    return Conversation.fromJson(response.data);
  }

  Future<void> leaveGroup(String id) async {
    await _dio.post('${ApiConstants.conversations}/$id/leave');
  }

  Future<void> addMember(String conversationId, String userId) async {
    await _dio.post(
      '${ApiConstants.conversations}/$conversationId/members',
      data: {'user_ids': [userId]},
    );
  }

  Future<void> removeMember(String conversationId, String userId) async {
    await _dio.delete('${ApiConstants.conversations}/$conversationId/members/$userId');
  }
}
