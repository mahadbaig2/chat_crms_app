import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
class User with _$User {
  const factory User({
    required String id,
    @JsonKey(name: 'crm_user_id') int? crmUserId,
    @JsonKey(name: 'full_name') required String fullName,
    @JsonKey(name: 'phone_number') String? phoneNumber,
    String? email,
    String? bio,
    @JsonKey(name: 'profile_photo_url') String? profilePhotoUrl,
    @JsonKey(name: 'is_active') @Default(true) bool isActive,
    String? role,
    @Default([]) List<UserWorkspace> workspaces,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson({
        ...json,
        if (json['id'] == null && json['user_id'] != null) 'id': json['user_id'],
      });
}

@freezed
class UserWorkspace with _$UserWorkspace {
  const factory UserWorkspace({
    required String id,
    required String name,
    required String slug,
    required String role,
  }) = _UserWorkspace;

  factory UserWorkspace.fromJson(Map<String, dynamic> json) =>
      _$UserWorkspaceFromJson(json);
}
