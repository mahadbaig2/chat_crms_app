import 'message.dart';

/// One hit from `GET /search/messages`.
class MessageGlobalSearchHit {
  final Message message;
  final GlobalSearchConversation conversation;
  final String? senderName;
  final String snippet;

  const MessageGlobalSearchHit({
    required this.message,
    required this.conversation,
    this.senderName,
    required this.snippet,
  });

  factory MessageGlobalSearchHit.fromJson(Map<String, dynamic> json) {
    return MessageGlobalSearchHit(
      message: Message.fromJson(json['message'] as Map<String, dynamic>),
      conversation: GlobalSearchConversation.fromJson(
        json['conversation'] as Map<String, dynamic>,
      ),
      senderName: json['sender_name'] as String?,
      snippet: json['snippet'] as String? ?? '',
    );
  }
}

class GlobalSearchConversation {
  final String id;
  final String type;
  final String? title;
  final String? avatarUrl;
  final GlobalSearchPeer? peer;

  const GlobalSearchConversation({
    required this.id,
    required this.type,
    this.title,
    this.avatarUrl,
    this.peer,
  });

  factory GlobalSearchConversation.fromJson(Map<String, dynamic> json) {
    return GlobalSearchConversation(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      peer: json['peer'] != null
          ? GlobalSearchPeer.fromJson(json['peer'] as Map<String, dynamic>)
          : null,
    );
  }

  String displayName(String? myId) {
    if (type == 'group') return title ?? 'Group';
    return peer?.fullName ?? title ?? 'Chat';
  }
}

class GlobalSearchPeer {
  final String userId;
  final String fullName;
  final String? profilePhotoUrl;

  const GlobalSearchPeer({
    required this.userId,
    required this.fullName,
    this.profilePhotoUrl,
  });

  factory GlobalSearchPeer.fromJson(Map<String, dynamic> json) {
    return GlobalSearchPeer(
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String,
      profilePhotoUrl: json['profile_photo_url'] as String?,
    );
  }
}
