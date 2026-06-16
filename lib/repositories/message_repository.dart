import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/message.dart';
import '../models/search_hit.dart';

class MessageRepository {
  final Dio _dio;

  MessageRepository(this._dio);

  Future<List<Message>> getMessages(String conversationId, {String? cursor}) async {
    final url = ApiConstants.messages.replaceFirst('{id}', conversationId);
    final response = await _dio.get(
      url,
      queryParameters: cursor != null ? {'cursor': cursor} : null,
    );
    
    final List items = response.data['items'];
    return items.map((json) => Message.fromJson(json)).toList();
  }

  Future<Message> sendMessage(
    String conversationId, {
    String? content,
    String? type,
    String? replyToId,
    List<Map<String, dynamic>>? mentions,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) async {
    final url = ApiConstants.messages.replaceFirst('{id}', conversationId);
    final data = <String, dynamic>{};
    if (content != null && content.isNotEmpty) data['body'] = content;
    if (type != null) data['message_type'] = type;
    if (replyToId != null) data['reply_to_message_id'] = replyToId;
    if (mentions != null && mentions.isNotEmpty) data['mentions'] = mentions;
    if (metadata != null) data['metadata'] = metadata;
    if (attachments != null && attachments.isNotEmpty) data['attachments'] = attachments;

    final response = await _dio.post(url, data: data);
    return Message.fromJson(response.data);
  }

  Future<void> markRead(String conversationId, String messageId) async {
    final url = ApiConstants.markRead.replaceFirst('{id}', conversationId);
    await _dio.post(
      url,
      data: {'message_id': messageId},
    );
  }

  Future<void> addReaction(String messageId, String emoji) async {
    final url = ApiConstants.messageDetails.replaceFirst('{id}', messageId).replaceFirst('/details', '/reactions');
    await _dio.post(
      url,
      data: {'emoji': emoji},
    );
  }

  Future<void> removeReaction(String messageId, String emoji) async {
    final url = ApiConstants.messageDetails.replaceFirst('{id}', messageId).replaceFirst('/details', '/reactions');
    await _dio.delete(
      url,
      queryParameters: {'emoji': emoji},
    );
  }

  Future<void> deleteForEveryone(String messageId) async {
    final url = ApiConstants.messageDetails.replaceFirst('{id}', messageId).replaceFirst('/details', '');
    await _dio.delete(url);
  }

  Future<Map<String, dynamic>> getMessageDetails(String messageId) async {
    final url = ApiConstants.messageDetails.replaceFirst('{id}', messageId);
    final response = await _dio.get(url);
    return response.data;
  }

  Future<Message> editMessage(String messageId, String content) async {
    final url = ApiConstants.messageDetails.replaceFirst('{id}', messageId).replaceFirst('/details', '');
    final response = await _dio.patch(
      url,
      data: {'body': content},
    );
    return Message.fromJson(response.data);
  }

  Future<List<Message>> searchInConversation(
    String conversationId,
    String query, {
    int limit = 30,
  }) async {
    final url = ApiConstants.conversationMessageSearch.replaceFirst('{id}', conversationId);
    final response = await _dio.get(
      url,
      queryParameters: {'q': query, 'limit': limit},
    );
    final List items = response.data['items'] ?? [];
    return items.map((json) => Message.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<MessageGlobalSearchHit>> searchGlobal(
    String query, {
    String? type,
    int limit = 30,
  }) async {
    final response = await _dio.get(
      ApiConstants.searchMessages,
      queryParameters: {
        'q': query,
        if (type != null) 'type': type,
        'limit': limit,
      },
    );
    final List items = response.data['items'] ?? [];
    return items
        .map((json) => MessageGlobalSearchHit.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
