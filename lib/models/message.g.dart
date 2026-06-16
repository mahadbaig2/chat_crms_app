// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MessageImpl _$$MessageImplFromJson(Map<String, dynamic> json) =>
    _$MessageImpl(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String?,
      content: json['body'] as String?,
      type: json['message_type'] as String,
      sentAt: DateTime.parse(json['sent_at'] as String),
      deliveredAt: json['delivered_at'] == null
          ? null
          : DateTime.parse(json['delivered_at'] as String),
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
      isDeleted: json['is_deleted'] as bool? ?? false,
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at'] as String),
      editedAt: json['edited_at'] == null
          ? null
          : DateTime.parse(json['edited_at'] as String),
      replyToId: json['reply_to_id'] as String?,
      replyTo: json['reply_to'] == null
          ? null
          : MessageReply.fromJson(json['reply_to'] as Map<String, dynamic>),
      reactions: (json['reactions'] as List<dynamic>?)
              ?.map((e) => MessageReaction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      mentions: (json['mentions'] as List<dynamic>?)
              ?.map((e) => MessageMention.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map(
                  (e) => MessageAttachment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$MessageImplToJson(_$MessageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'conversation_id': instance.conversationId,
      'sender_id': instance.senderId,
      'body': instance.content,
      'message_type': instance.type,
      'sent_at': instance.sentAt.toIso8601String(),
      'delivered_at': instance.deliveredAt?.toIso8601String(),
      'read_at': instance.readAt?.toIso8601String(),
      'is_deleted': instance.isDeleted,
      'deleted_at': instance.deletedAt?.toIso8601String(),
      'edited_at': instance.editedAt?.toIso8601String(),
      'reply_to_id': instance.replyToId,
      'reply_to': instance.replyTo,
      'reactions': instance.reactions,
      'mentions': instance.mentions,
      'attachments': instance.attachments,
      'metadata': instance.metadata,
    };

_$MessageAttachmentImpl _$$MessageAttachmentImplFromJson(
        Map<String, dynamic> json) =>
    _$MessageAttachmentImpl(
      id: json['id'] as String,
      fileUrl: json['file_url'] as String,
      fileName: json['file_name'] as String,
      mimeType: json['mime_type'] as String,
      fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
      thumbnailUrl: json['thumbnail_url'] as String?,
    );

Map<String, dynamic> _$$MessageAttachmentImplToJson(
        _$MessageAttachmentImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'file_url': instance.fileUrl,
      'file_name': instance.fileName,
      'mime_type': instance.mimeType,
      'file_size': instance.fileSize,
      'thumbnail_url': instance.thumbnailUrl,
    };

_$MessageReactionImpl _$$MessageReactionImplFromJson(
        Map<String, dynamic> json) =>
    _$MessageReactionImpl(
      emoji: json['emoji'] as String,
      userIds:
          (json['user_ids'] as List<dynamic>).map((e) => e as String).toList(),
      count: (json['count'] as num).toInt(),
    );

Map<String, dynamic> _$$MessageReactionImplToJson(
        _$MessageReactionImpl instance) =>
    <String, dynamic>{
      'emoji': instance.emoji,
      'user_ids': instance.userIds,
      'count': instance.count,
    };

_$MessageReplyImpl _$$MessageReplyImplFromJson(Map<String, dynamic> json) =>
    _$MessageReplyImpl(
      id: json['id'] as String,
      senderId: json['sender_id'] as String?,
      senderName: json['sender_name'] as String?,
      messageType: json['message_type'] as String,
      bodyPreview: json['body_preview'] as String?,
      deleted: json['deleted'] as bool,
    );

Map<String, dynamic> _$$MessageReplyImplToJson(_$MessageReplyImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sender_id': instance.senderId,
      'sender_name': instance.senderName,
      'message_type': instance.messageType,
      'body_preview': instance.bodyPreview,
      'deleted': instance.deleted,
    };

_$MessageMentionImpl _$$MessageMentionImplFromJson(Map<String, dynamic> json) =>
    _$MessageMentionImpl(
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String,
      offset: (json['offset'] as num).toInt(),
      length: (json['length'] as num).toInt(),
    );

Map<String, dynamic> _$$MessageMentionImplToJson(
        _$MessageMentionImpl instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'full_name': instance.fullName,
      'offset': instance.offset,
      'length': instance.length,
    };
