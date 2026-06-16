// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserImpl _$$UserImplFromJson(Map<String, dynamic> json) => _$UserImpl(
      id: json['id'] as String,
      crmUserId: (json['crm_user_id'] as num?)?.toInt(),
      fullName: json['full_name'] as String,
      phoneNumber: json['phone_number'] as String?,
      email: json['email'] as String?,
      bio: json['bio'] as String?,
      profilePhotoUrl: json['profile_photo_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      role: json['role'] as String?,
      workspaces: (json['workspaces'] as List<dynamic>?)
              ?.map((e) => UserWorkspace.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$UserImplToJson(_$UserImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'crm_user_id': instance.crmUserId,
      'full_name': instance.fullName,
      'phone_number': instance.phoneNumber,
      'email': instance.email,
      'bio': instance.bio,
      'profile_photo_url': instance.profilePhotoUrl,
      'is_active': instance.isActive,
      'role': instance.role,
      'workspaces': instance.workspaces,
    };

_$UserWorkspaceImpl _$$UserWorkspaceImplFromJson(Map<String, dynamic> json) =>
    _$UserWorkspaceImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      role: json['role'] as String,
    );

Map<String, dynamic> _$$UserWorkspaceImplToJson(_$UserWorkspaceImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'slug': instance.slug,
      'role': instance.role,
    };
