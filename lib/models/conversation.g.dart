// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ConversationImpl _$$ConversationImplFromJson(Map<String, dynamic> json) =>
    _$ConversationImpl(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      workspaceId: json['workspace_id'] as String?,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      lastMessage: json['last_message'] == null
          ? null
          : LastMessage.fromJson(json['last_message'] as Map<String, dynamic>),
      participants: (json['participants'] as List<dynamic>?)
              ?.map((e) =>
                  ConversationParticipant.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$ConversationImplToJson(_$ConversationImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'title': instance.title,
      'avatar_url': instance.avatarUrl,
      'workspace_id': instance.workspaceId,
      'updated_at': instance.updatedAt?.toIso8601String(),
      'unread_count': instance.unreadCount,
      'last_message': instance.lastMessage,
      'participants': instance.participants,
    };

_$LastMessageImpl _$$LastMessageImplFromJson(Map<String, dynamic> json) =>
    _$LastMessageImpl(
      id: json['id'] as String,
      senderId: json['sender_id'] as String?,
      messageType: json['message_type'] as String,
      preview: json['preview'] as String?,
      sentAt: DateTime.parse(json['sent_at'] as String),
    );

Map<String, dynamic> _$$LastMessageImplToJson(_$LastMessageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sender_id': instance.senderId,
      'message_type': instance.messageType,
      'preview': instance.preview,
      'sent_at': instance.sentAt.toIso8601String(),
    };

_$ConversationParticipantImpl _$$ConversationParticipantImplFromJson(
        Map<String, dynamic> json) =>
    _$ConversationParticipantImpl(
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String,
      profilePhotoUrl: json['profile_photo_url'] as String?,
      role: json['role'] as String,
      isMuted: json['is_muted'] as bool? ?? false,
      lastReadAt: json['last_read_at'] == null
          ? null
          : DateTime.parse(json['last_read_at'] as String),
      lastDeliveredAt: json['last_delivered_at'] == null
          ? null
          : DateTime.parse(json['last_delivered_at'] as String),
      lastSeenAt: json['last_seen_at'] == null
          ? null
          : DateTime.parse(json['last_seen_at'] as String),
      isOnline: json['is_online'] as bool? ?? false,
    );

Map<String, dynamic> _$$ConversationParticipantImplToJson(
        _$ConversationParticipantImpl instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'full_name': instance.fullName,
      'profile_photo_url': instance.profilePhotoUrl,
      'role': instance.role,
      'is_muted': instance.isMuted,
      'last_read_at': instance.lastReadAt?.toIso8601String(),
      'last_delivered_at': instance.lastDeliveredAt?.toIso8601String(),
      'last_seen_at': instance.lastSeenAt?.toIso8601String(),
      'is_online': instance.isOnline,
    };
