import 'package:freezed_annotation/freezed_annotation.dart';

part 'conversation.freezed.dart';
part 'conversation.g.dart';

@freezed
class Conversation with _$Conversation {
  const factory Conversation({
    required String id,
    required String type, // 'direct' or 'group'
    String? title,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'workspace_id') String? workspaceId,
    @JsonKey(name: 'updated_at') DateTime? updatedAt,
    @JsonKey(name: 'unread_count') @Default(0) int unreadCount,
    @JsonKey(name: 'last_message') LastMessage? lastMessage,
    @Default([]) List<ConversationParticipant> participants,
  }) = _Conversation;

  factory Conversation.fromJson(Map<String, dynamic> json) =>
      _$ConversationFromJson(json);
}

@freezed
class LastMessage with _$LastMessage {
  const factory LastMessage({
    required String id,
    @JsonKey(name: 'sender_id') String? senderId,
    @JsonKey(name: 'message_type') required String messageType,
    String? preview,
    @JsonKey(name: 'sent_at') required DateTime sentAt,
  }) = _LastMessage;

  factory LastMessage.fromJson(Map<String, dynamic> json) =>
      _$LastMessageFromJson(json);
}

@freezed
class ConversationParticipant with _$ConversationParticipant {
  const factory ConversationParticipant({
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'full_name') required String fullName,
    @JsonKey(name: 'profile_photo_url') String? profilePhotoUrl,
    required String role,
    @JsonKey(name: 'is_muted') @Default(false) bool isMuted,
    @JsonKey(name: 'last_read_at') DateTime? lastReadAt,
    @JsonKey(name: 'last_delivered_at') DateTime? lastDeliveredAt,
    @JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,
    @JsonKey(name: 'is_online') @Default(false) bool isOnline,
  }) = _ConversationParticipant;

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) =>
      _$ConversationParticipantFromJson(json);
}

extension ConversationX on Conversation {
  String getDisplayName(String? currentUserId) {
    if (type == 'group') return title ?? 'Unnamed Group';
    
    if (participants.isEmpty) return title ?? 'Chat';
    
    try {
      final peer = participants.firstWhere(
        (p) => p.userId != currentUserId,
        orElse: () => participants.first,
      );
      return peer.fullName;
    } catch (_) {
      return title ?? 'Chat';
    }
  }

  bool isOnlineStatus(String? currentUserId) {
    if (type == 'group') return false;
    
    return participants.any((p) => 
      p.userId != currentUserId && p.isOnline
    );
  }
}
