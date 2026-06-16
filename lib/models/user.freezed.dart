// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

User _$UserFromJson(Map<String, dynamic> json) {
  return _User.fromJson(json);
}

/// @nodoc
mixin _$User {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'crm_user_id')
  int? get crmUserId => throw _privateConstructorUsedError;
  @JsonKey(name: 'full_name')
  String get fullName => throw _privateConstructorUsedError;
  @JsonKey(name: 'phone_number')
  String? get phoneNumber => throw _privateConstructorUsedError;
  String? get email => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  @JsonKey(name: 'profile_photo_url')
  String? get profilePhotoUrl => throw _privateConstructorUsedError;
  @JsonKey(name: 'is_active')
  bool get isActive => throw _privateConstructorUsedError;
  String? get role => throw _privateConstructorUsedError;
  List<UserWorkspace> get workspaces => throw _privateConstructorUsedError;

  /// Serializes this User to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of User
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserCopyWith<User> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserCopyWith<$Res> {
  factory $UserCopyWith(User value, $Res Function(User) then) =
      _$UserCopyWithImpl<$Res, User>;
  @useResult
  $Res call(
      {String id,
      @JsonKey(name: 'crm_user_id') int? crmUserId,
      @JsonKey(name: 'full_name') String fullName,
      @JsonKey(name: 'phone_number') String? phoneNumber,
      String? email,
      String? bio,
      @JsonKey(name: 'profile_photo_url') String? profilePhotoUrl,
      @JsonKey(name: 'is_active') bool isActive,
      String? role,
      List<UserWorkspace> workspaces});
}

/// @nodoc
class _$UserCopyWithImpl<$Res, $Val extends User>
    implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of User
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? crmUserId = freezed,
    Object? fullName = null,
    Object? phoneNumber = freezed,
    Object? email = freezed,
    Object? bio = freezed,
    Object? profilePhotoUrl = freezed,
    Object? isActive = null,
    Object? role = freezed,
    Object? workspaces = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      crmUserId: freezed == crmUserId
          ? _value.crmUserId
          : crmUserId // ignore: cast_nullable_to_non_nullable
              as int?,
      fullName: null == fullName
          ? _value.fullName
          : fullName // ignore: cast_nullable_to_non_nullable
              as String,
      phoneNumber: freezed == phoneNumber
          ? _value.phoneNumber
          : phoneNumber // ignore: cast_nullable_to_non_nullable
              as String?,
      email: freezed == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      profilePhotoUrl: freezed == profilePhotoUrl
          ? _value.profilePhotoUrl
          : profilePhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isActive: null == isActive
          ? _value.isActive
          : isActive // ignore: cast_nullable_to_non_nullable
              as bool,
      role: freezed == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String?,
      workspaces: null == workspaces
          ? _value.workspaces
          : workspaces // ignore: cast_nullable_to_non_nullable
              as List<UserWorkspace>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$UserImplCopyWith<$Res> implements $UserCopyWith<$Res> {
  factory _$$UserImplCopyWith(
          _$UserImpl value, $Res Function(_$UserImpl) then) =
      __$$UserImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      @JsonKey(name: 'crm_user_id') int? crmUserId,
      @JsonKey(name: 'full_name') String fullName,
      @JsonKey(name: 'phone_number') String? phoneNumber,
      String? email,
      String? bio,
      @JsonKey(name: 'profile_photo_url') String? profilePhotoUrl,
      @JsonKey(name: 'is_active') bool isActive,
      String? role,
      List<UserWorkspace> workspaces});
}

/// @nodoc
class __$$UserImplCopyWithImpl<$Res>
    extends _$UserCopyWithImpl<$Res, _$UserImpl>
    implements _$$UserImplCopyWith<$Res> {
  __$$UserImplCopyWithImpl(_$UserImpl _value, $Res Function(_$UserImpl) _then)
      : super(_value, _then);

  /// Create a copy of User
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? crmUserId = freezed,
    Object? fullName = null,
    Object? phoneNumber = freezed,
    Object? email = freezed,
    Object? bio = freezed,
    Object? profilePhotoUrl = freezed,
    Object? isActive = null,
    Object? role = freezed,
    Object? workspaces = null,
  }) {
    return _then(_$UserImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      crmUserId: freezed == crmUserId
          ? _value.crmUserId
          : crmUserId // ignore: cast_nullable_to_non_nullable
              as int?,
      fullName: null == fullName
          ? _value.fullName
          : fullName // ignore: cast_nullable_to_non_nullable
              as String,
      phoneNumber: freezed == phoneNumber
          ? _value.phoneNumber
          : phoneNumber // ignore: cast_nullable_to_non_nullable
              as String?,
      email: freezed == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      profilePhotoUrl: freezed == profilePhotoUrl
          ? _value.profilePhotoUrl
          : profilePhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isActive: null == isActive
          ? _value.isActive
          : isActive // ignore: cast_nullable_to_non_nullable
              as bool,
      role: freezed == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String?,
      workspaces: null == workspaces
          ? _value._workspaces
          : workspaces // ignore: cast_nullable_to_non_nullable
              as List<UserWorkspace>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$UserImpl implements _User {
  const _$UserImpl(
      {required this.id,
      @JsonKey(name: 'crm_user_id') this.crmUserId,
      @JsonKey(name: 'full_name') required this.fullName,
      @JsonKey(name: 'phone_number') this.phoneNumber,
      this.email,
      this.bio,
      @JsonKey(name: 'profile_photo_url') this.profilePhotoUrl,
      @JsonKey(name: 'is_active') this.isActive = true,
      this.role,
      final List<UserWorkspace> workspaces = const []})
      : _workspaces = workspaces;

  factory _$UserImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'crm_user_id')
  final int? crmUserId;
  @override
  @JsonKey(name: 'full_name')
  final String fullName;
  @override
  @JsonKey(name: 'phone_number')
  final String? phoneNumber;
  @override
  final String? email;
  @override
  final String? bio;
  @override
  @JsonKey(name: 'profile_photo_url')
  final String? profilePhotoUrl;
  @override
  @JsonKey(name: 'is_active')
  final bool isActive;
  @override
  final String? role;
  final List<UserWorkspace> _workspaces;
  @override
  @JsonKey()
  List<UserWorkspace> get workspaces {
    if (_workspaces is EqualUnmodifiableListView) return _workspaces;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_workspaces);
  }

  @override
  String toString() {
    return 'User(id: $id, crmUserId: $crmUserId, fullName: $fullName, phoneNumber: $phoneNumber, email: $email, bio: $bio, profilePhotoUrl: $profilePhotoUrl, isActive: $isActive, role: $role, workspaces: $workspaces)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.crmUserId, crmUserId) ||
                other.crmUserId == crmUserId) &&
            (identical(other.fullName, fullName) ||
                other.fullName == fullName) &&
            (identical(other.phoneNumber, phoneNumber) ||
                other.phoneNumber == phoneNumber) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            (identical(other.profilePhotoUrl, profilePhotoUrl) ||
                other.profilePhotoUrl == profilePhotoUrl) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.role, role) || other.role == role) &&
            const DeepCollectionEquality()
                .equals(other._workspaces, _workspaces));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      crmUserId,
      fullName,
      phoneNumber,
      email,
      bio,
      profilePhotoUrl,
      isActive,
      role,
      const DeepCollectionEquality().hash(_workspaces));

  /// Create a copy of User
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserImplCopyWith<_$UserImpl> get copyWith =>
      __$$UserImplCopyWithImpl<_$UserImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserImplToJson(
      this,
    );
  }
}

abstract class _User implements User {
  const factory _User(
      {required final String id,
      @JsonKey(name: 'crm_user_id') final int? crmUserId,
      @JsonKey(name: 'full_name') required final String fullName,
      @JsonKey(name: 'phone_number') final String? phoneNumber,
      final String? email,
      final String? bio,
      @JsonKey(name: 'profile_photo_url') final String? profilePhotoUrl,
      @JsonKey(name: 'is_active') final bool isActive,
      final String? role,
      final List<UserWorkspace> workspaces}) = _$UserImpl;

  factory _User.fromJson(Map<String, dynamic> json) = _$UserImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'crm_user_id')
  int? get crmUserId;
  @override
  @JsonKey(name: 'full_name')
  String get fullName;
  @override
  @JsonKey(name: 'phone_number')
  String? get phoneNumber;
  @override
  String? get email;
  @override
  String? get bio;
  @override
  @JsonKey(name: 'profile_photo_url')
  String? get profilePhotoUrl;
  @override
  @JsonKey(name: 'is_active')
  bool get isActive;
  @override
  String? get role;
  @override
  List<UserWorkspace> get workspaces;

  /// Create a copy of User
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserImplCopyWith<_$UserImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

UserWorkspace _$UserWorkspaceFromJson(Map<String, dynamic> json) {
  return _UserWorkspace.fromJson(json);
}

/// @nodoc
mixin _$UserWorkspace {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get slug => throw _privateConstructorUsedError;
  String get role => throw _privateConstructorUsedError;

  /// Serializes this UserWorkspace to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserWorkspace
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserWorkspaceCopyWith<UserWorkspace> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserWorkspaceCopyWith<$Res> {
  factory $UserWorkspaceCopyWith(
          UserWorkspace value, $Res Function(UserWorkspace) then) =
      _$UserWorkspaceCopyWithImpl<$Res, UserWorkspace>;
  @useResult
  $Res call({String id, String name, String slug, String role});
}

/// @nodoc
class _$UserWorkspaceCopyWithImpl<$Res, $Val extends UserWorkspace>
    implements $UserWorkspaceCopyWith<$Res> {
  _$UserWorkspaceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserWorkspace
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? slug = null,
    Object? role = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      slug: null == slug
          ? _value.slug
          : slug // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$UserWorkspaceImplCopyWith<$Res>
    implements $UserWorkspaceCopyWith<$Res> {
  factory _$$UserWorkspaceImplCopyWith(
          _$UserWorkspaceImpl value, $Res Function(_$UserWorkspaceImpl) then) =
      __$$UserWorkspaceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String id, String name, String slug, String role});
}

/// @nodoc
class __$$UserWorkspaceImplCopyWithImpl<$Res>
    extends _$UserWorkspaceCopyWithImpl<$Res, _$UserWorkspaceImpl>
    implements _$$UserWorkspaceImplCopyWith<$Res> {
  __$$UserWorkspaceImplCopyWithImpl(
      _$UserWorkspaceImpl _value, $Res Function(_$UserWorkspaceImpl) _then)
      : super(_value, _then);

  /// Create a copy of UserWorkspace
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? slug = null,
    Object? role = null,
  }) {
    return _then(_$UserWorkspaceImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      slug: null == slug
          ? _value.slug
          : slug // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$UserWorkspaceImpl implements _UserWorkspace {
  const _$UserWorkspaceImpl(
      {required this.id,
      required this.name,
      required this.slug,
      required this.role});

  factory _$UserWorkspaceImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserWorkspaceImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String slug;
  @override
  final String role;

  @override
  String toString() {
    return 'UserWorkspace(id: $id, name: $name, slug: $slug, role: $role)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserWorkspaceImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.slug, slug) || other.slug == slug) &&
            (identical(other.role, role) || other.role == role));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, name, slug, role);

  /// Create a copy of UserWorkspace
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserWorkspaceImplCopyWith<_$UserWorkspaceImpl> get copyWith =>
      __$$UserWorkspaceImplCopyWithImpl<_$UserWorkspaceImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserWorkspaceImplToJson(
      this,
    );
  }
}

abstract class _UserWorkspace implements UserWorkspace {
  const factory _UserWorkspace(
      {required final String id,
      required final String name,
      required final String slug,
      required final String role}) = _$UserWorkspaceImpl;

  factory _UserWorkspace.fromJson(Map<String, dynamic> json) =
      _$UserWorkspaceImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get slug;
  @override
  String get role;

  /// Create a copy of UserWorkspace
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserWorkspaceImplCopyWith<_$UserWorkspaceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
