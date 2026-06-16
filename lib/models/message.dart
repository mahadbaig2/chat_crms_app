import 'package:freezed_annotation/freezed_annotation.dart';

part 'message.freezed.dart';
part 'message.g.dart';

@freezed
class Message with _$Message {
  const factory Message({
    required String id,
    @JsonKey(name: 'conversation_id') required String conversationId,
    @JsonKey(name: 'sender_id') String? senderId,
    @JsonKey(name: 'body') String? content, // Use 'body' from API
    @JsonKey(name: 'message_type') required String type,
    @JsonKey(name: 'sent_at') required DateTime sentAt,
    @JsonKey(name: 'delivered_at') DateTime? deliveredAt,
    @JsonKey(name: 'read_at') DateTime? readAt,
    @JsonKey(name: 'is_deleted') @Default(false) bool isDeleted,
    @JsonKey(name: 'deleted_at') DateTime? deletedAt,
    @JsonKey(name: 'edited_at') DateTime? editedAt,
    @JsonKey(name: 'reply_to_id') String? replyToId,
    @JsonKey(name: 'reply_to') MessageReply? replyTo,
    @Default([]) List<MessageReaction> reactions,
    @Default([]) List<MessageMention> mentions,
    @Default([]) List<MessageAttachment> attachments,
    Map<String, dynamic>? metadata,
  }) = _Message;

  factory Message.fromJson(Map<String, dynamic> json) => _$MessageFromJson(json);
}

@freezed
class MessageAttachment with _$MessageAttachment {
  const factory MessageAttachment({
    required String id,
    @JsonKey(name: 'file_url') required String fileUrl,
    @JsonKey(name: 'file_name') required String fileName,
    @JsonKey(name: 'mime_type') required String mimeType,
    @JsonKey(name: 'file_size') @Default(0) int fileSize,
    @JsonKey(name: 'thumbnail_url') String? thumbnailUrl,
  }) = _MessageAttachment;

  factory MessageAttachment.fromJson(Map<String, dynamic> json) =>
      _$MessageAttachmentFromJson(json);
}

@freezed
class MessageReaction with _$MessageReaction {
  const factory MessageReaction({
    required String emoji,
    @JsonKey(name: 'user_ids') required List<String> userIds,
    required int count,
  }) = _MessageReaction;

  factory MessageReaction.fromJson(Map<String, dynamic> json) =>
      _$MessageReactionFromJson(json);
}

@freezed
class MessageReply with _$MessageReply {
  const factory MessageReply({
    required String id,
    @JsonKey(name: 'sender_id') String? senderId,
    @JsonKey(name: 'sender_name') String? senderName,
    @JsonKey(name: 'message_type') required String messageType,
    @JsonKey(name: 'body_preview') String? bodyPreview,
    required bool deleted,
  }) = _MessageReply;

  factory MessageReply.fromJson(Map<String, dynamic> json) =>
      _$MessageReplyFromJson(json);
}

@freezed
class MessageMention with _$MessageMention {
  const factory MessageMention({
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'full_name') required String fullName,
    required int offset,
    required int length,
  }) = _MessageMention;

  factory MessageMention.fromJson(Map<String, dynamic> json) =>
      _$MessageMentionFromJson(json);
}
