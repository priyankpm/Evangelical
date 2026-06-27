// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UserModel implements DiagnosticableTreeMixin {

 String? get userId; String? get name; String? get deviceToken; String? get birthday; int? get videoCredits; int? get imageCredits; String? get emailId; String? get phoneNumber; int? get interruptionsPerDay; String? get subscriptionType; String? get onboardingStage; List<String>? get personalityTags; String? get gender; String? get role; int? get subscriptionLevel; String? get accountStatus; String? get voiceCommand; bool get loading; bool get updateLoading;
/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserModelCopyWith<UserModel> get copyWith => _$UserModelCopyWithImpl<UserModel>(this as UserModel, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'UserModel'))
    ..add(DiagnosticsProperty('userId', userId))..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('deviceToken', deviceToken))..add(DiagnosticsProperty('birthday', birthday))..add(DiagnosticsProperty('videoCredits', videoCredits))..add(DiagnosticsProperty('imageCredits', imageCredits))..add(DiagnosticsProperty('emailId', emailId))..add(DiagnosticsProperty('phoneNumber', phoneNumber))..add(DiagnosticsProperty('interruptionsPerDay', interruptionsPerDay))..add(DiagnosticsProperty('subscriptionType', subscriptionType))..add(DiagnosticsProperty('onboardingStage', onboardingStage))..add(DiagnosticsProperty('personalityTags', personalityTags))..add(DiagnosticsProperty('gender', gender))..add(DiagnosticsProperty('role', role))..add(DiagnosticsProperty('subscriptionLevel', subscriptionLevel))..add(DiagnosticsProperty('accountStatus', accountStatus))..add(DiagnosticsProperty('voiceCommand', voiceCommand))..add(DiagnosticsProperty('loading', loading))..add(DiagnosticsProperty('updateLoading', updateLoading));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserModel&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.deviceToken, deviceToken) || other.deviceToken == deviceToken)&&(identical(other.birthday, birthday) || other.birthday == birthday)&&(identical(other.videoCredits, videoCredits) || other.videoCredits == videoCredits)&&(identical(other.imageCredits, imageCredits) || other.imageCredits == imageCredits)&&(identical(other.emailId, emailId) || other.emailId == emailId)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.interruptionsPerDay, interruptionsPerDay) || other.interruptionsPerDay == interruptionsPerDay)&&(identical(other.subscriptionType, subscriptionType) || other.subscriptionType == subscriptionType)&&(identical(other.onboardingStage, onboardingStage) || other.onboardingStage == onboardingStage)&&const DeepCollectionEquality().equals(other.personalityTags, personalityTags)&&(identical(other.gender, gender) || other.gender == gender)&&(identical(other.role, role) || other.role == role)&&(identical(other.subscriptionLevel, subscriptionLevel) || other.subscriptionLevel == subscriptionLevel)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus)&&(identical(other.voiceCommand, voiceCommand) || other.voiceCommand == voiceCommand)&&(identical(other.loading, loading) || other.loading == loading)&&(identical(other.updateLoading, updateLoading) || other.updateLoading == updateLoading));
}


@override
int get hashCode => Object.hashAll([runtimeType,userId,name,deviceToken,birthday,videoCredits,imageCredits,emailId,phoneNumber,interruptionsPerDay,subscriptionType,onboardingStage,const DeepCollectionEquality().hash(personalityTags),gender,role,subscriptionLevel,accountStatus,voiceCommand,loading,updateLoading]);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'UserModel(userId: $userId, name: $name, deviceToken: $deviceToken, birthday: $birthday, videoCredits: $videoCredits, imageCredits: $imageCredits, emailId: $emailId, phoneNumber: $phoneNumber, interruptionsPerDay: $interruptionsPerDay, subscriptionType: $subscriptionType, onboardingStage: $onboardingStage, personalityTags: $personalityTags, gender: $gender, role: $role, subscriptionLevel: $subscriptionLevel, accountStatus: $accountStatus, voiceCommand: $voiceCommand, loading: $loading, updateLoading: $updateLoading)';
}


}

/// @nodoc
abstract mixin class $UserModelCopyWith<$Res>  {
  factory $UserModelCopyWith(UserModel value, $Res Function(UserModel) _then) = _$UserModelCopyWithImpl;
@useResult
$Res call({
 String? userId, String? name, String? deviceToken, String? birthday, int? videoCredits, int? imageCredits, String? emailId, String? phoneNumber, int? interruptionsPerDay, String? subscriptionType, String? onboardingStage, List<String>? personalityTags, String? gender, String? role, int? subscriptionLevel, String? accountStatus, String? voiceCommand, bool loading, bool updateLoading
});




}
/// @nodoc
class _$UserModelCopyWithImpl<$Res>
    implements $UserModelCopyWith<$Res> {
  _$UserModelCopyWithImpl(this._self, this._then);

  final UserModel _self;
  final $Res Function(UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = freezed,Object? name = freezed,Object? deviceToken = freezed,Object? birthday = freezed,Object? videoCredits = freezed,Object? imageCredits = freezed,Object? emailId = freezed,Object? phoneNumber = freezed,Object? interruptionsPerDay = freezed,Object? subscriptionType = freezed,Object? onboardingStage = freezed,Object? personalityTags = freezed,Object? gender = freezed,Object? role = freezed,Object? subscriptionLevel = freezed,Object? accountStatus = freezed,Object? voiceCommand = freezed,Object? loading = null,Object? updateLoading = null,}) {
  return _then(_self.copyWith(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,deviceToken: freezed == deviceToken ? _self.deviceToken : deviceToken // ignore: cast_nullable_to_non_nullable
as String?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as String?,videoCredits: freezed == videoCredits ? _self.videoCredits : videoCredits // ignore: cast_nullable_to_non_nullable
as int?,imageCredits: freezed == imageCredits ? _self.imageCredits : imageCredits // ignore: cast_nullable_to_non_nullable
as int?,emailId: freezed == emailId ? _self.emailId : emailId // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,interruptionsPerDay: freezed == interruptionsPerDay ? _self.interruptionsPerDay : interruptionsPerDay // ignore: cast_nullable_to_non_nullable
as int?,subscriptionType: freezed == subscriptionType ? _self.subscriptionType : subscriptionType // ignore: cast_nullable_to_non_nullable
as String?,onboardingStage: freezed == onboardingStage ? _self.onboardingStage : onboardingStage // ignore: cast_nullable_to_non_nullable
as String?,personalityTags: freezed == personalityTags ? _self.personalityTags : personalityTags // ignore: cast_nullable_to_non_nullable
as List<String>?,gender: freezed == gender ? _self.gender : gender // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,subscriptionLevel: freezed == subscriptionLevel ? _self.subscriptionLevel : subscriptionLevel // ignore: cast_nullable_to_non_nullable
as int?,accountStatus: freezed == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String?,voiceCommand: freezed == voiceCommand ? _self.voiceCommand : voiceCommand // ignore: cast_nullable_to_non_nullable
as String?,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,updateLoading: null == updateLoading ? _self.updateLoading : updateLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [UserModel].
extension UserModelPatterns on UserModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserModel value)  $default,){
final _that = this;
switch (_that) {
case _UserModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserModel value)?  $default,){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? userId,  String? name,  String? deviceToken,  String? birthday,  int? videoCredits,  int? imageCredits,  String? emailId,  String? phoneNumber,  int? interruptionsPerDay,  String? subscriptionType,  String? onboardingStage,  List<String>? personalityTags,  String? gender,  String? role,  int? subscriptionLevel,  String? accountStatus,  String? voiceCommand,  bool loading,  bool updateLoading)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.userId,_that.name,_that.deviceToken,_that.birthday,_that.videoCredits,_that.imageCredits,_that.emailId,_that.phoneNumber,_that.interruptionsPerDay,_that.subscriptionType,_that.onboardingStage,_that.personalityTags,_that.gender,_that.role,_that.subscriptionLevel,_that.accountStatus,_that.voiceCommand,_that.loading,_that.updateLoading);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? userId,  String? name,  String? deviceToken,  String? birthday,  int? videoCredits,  int? imageCredits,  String? emailId,  String? phoneNumber,  int? interruptionsPerDay,  String? subscriptionType,  String? onboardingStage,  List<String>? personalityTags,  String? gender,  String? role,  int? subscriptionLevel,  String? accountStatus,  String? voiceCommand,  bool loading,  bool updateLoading)  $default,) {final _that = this;
switch (_that) {
case _UserModel():
return $default(_that.userId,_that.name,_that.deviceToken,_that.birthday,_that.videoCredits,_that.imageCredits,_that.emailId,_that.phoneNumber,_that.interruptionsPerDay,_that.subscriptionType,_that.onboardingStage,_that.personalityTags,_that.gender,_that.role,_that.subscriptionLevel,_that.accountStatus,_that.voiceCommand,_that.loading,_that.updateLoading);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? userId,  String? name,  String? deviceToken,  String? birthday,  int? videoCredits,  int? imageCredits,  String? emailId,  String? phoneNumber,  int? interruptionsPerDay,  String? subscriptionType,  String? onboardingStage,  List<String>? personalityTags,  String? gender,  String? role,  int? subscriptionLevel,  String? accountStatus,  String? voiceCommand,  bool loading,  bool updateLoading)?  $default,) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.userId,_that.name,_that.deviceToken,_that.birthday,_that.videoCredits,_that.imageCredits,_that.emailId,_that.phoneNumber,_that.interruptionsPerDay,_that.subscriptionType,_that.onboardingStage,_that.personalityTags,_that.gender,_that.role,_that.subscriptionLevel,_that.accountStatus,_that.voiceCommand,_that.loading,_that.updateLoading);case _:
  return null;

}
}

}

/// @nodoc


class _UserModel extends UserModel with DiagnosticableTreeMixin {
  const _UserModel({this.userId, this.name, this.deviceToken, this.birthday, this.videoCredits, this.imageCredits, this.emailId, this.phoneNumber, this.interruptionsPerDay, this.subscriptionType, this.onboardingStage, final  List<String>? personalityTags, this.gender, this.role, this.subscriptionLevel, this.accountStatus, this.voiceCommand, this.loading = false, this.updateLoading = false}): _personalityTags = personalityTags,super._();
  

@override final  String? userId;
@override final  String? name;
@override final  String? deviceToken;
@override final  String? birthday;
@override final  int? videoCredits;
@override final  int? imageCredits;
@override final  String? emailId;
@override final  String? phoneNumber;
@override final  int? interruptionsPerDay;
@override final  String? subscriptionType;
@override final  String? onboardingStage;
 final  List<String>? _personalityTags;
@override List<String>? get personalityTags {
  final value = _personalityTags;
  if (value == null) return null;
  if (_personalityTags is EqualUnmodifiableListView) return _personalityTags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? gender;
@override final  String? role;
@override final  int? subscriptionLevel;
@override final  String? accountStatus;
@override final  String? voiceCommand;
@override@JsonKey() final  bool loading;
@override@JsonKey() final  bool updateLoading;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserModelCopyWith<_UserModel> get copyWith => __$UserModelCopyWithImpl<_UserModel>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'UserModel'))
    ..add(DiagnosticsProperty('userId', userId))..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('deviceToken', deviceToken))..add(DiagnosticsProperty('birthday', birthday))..add(DiagnosticsProperty('videoCredits', videoCredits))..add(DiagnosticsProperty('imageCredits', imageCredits))..add(DiagnosticsProperty('emailId', emailId))..add(DiagnosticsProperty('phoneNumber', phoneNumber))..add(DiagnosticsProperty('interruptionsPerDay', interruptionsPerDay))..add(DiagnosticsProperty('subscriptionType', subscriptionType))..add(DiagnosticsProperty('onboardingStage', onboardingStage))..add(DiagnosticsProperty('personalityTags', personalityTags))..add(DiagnosticsProperty('gender', gender))..add(DiagnosticsProperty('role', role))..add(DiagnosticsProperty('subscriptionLevel', subscriptionLevel))..add(DiagnosticsProperty('accountStatus', accountStatus))..add(DiagnosticsProperty('voiceCommand', voiceCommand))..add(DiagnosticsProperty('loading', loading))..add(DiagnosticsProperty('updateLoading', updateLoading));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserModel&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.deviceToken, deviceToken) || other.deviceToken == deviceToken)&&(identical(other.birthday, birthday) || other.birthday == birthday)&&(identical(other.videoCredits, videoCredits) || other.videoCredits == videoCredits)&&(identical(other.imageCredits, imageCredits) || other.imageCredits == imageCredits)&&(identical(other.emailId, emailId) || other.emailId == emailId)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.interruptionsPerDay, interruptionsPerDay) || other.interruptionsPerDay == interruptionsPerDay)&&(identical(other.subscriptionType, subscriptionType) || other.subscriptionType == subscriptionType)&&(identical(other.onboardingStage, onboardingStage) || other.onboardingStage == onboardingStage)&&const DeepCollectionEquality().equals(other._personalityTags, _personalityTags)&&(identical(other.gender, gender) || other.gender == gender)&&(identical(other.role, role) || other.role == role)&&(identical(other.subscriptionLevel, subscriptionLevel) || other.subscriptionLevel == subscriptionLevel)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus)&&(identical(other.voiceCommand, voiceCommand) || other.voiceCommand == voiceCommand)&&(identical(other.loading, loading) || other.loading == loading)&&(identical(other.updateLoading, updateLoading) || other.updateLoading == updateLoading));
}


@override
int get hashCode => Object.hashAll([runtimeType,userId,name,deviceToken,birthday,videoCredits,imageCredits,emailId,phoneNumber,interruptionsPerDay,subscriptionType,onboardingStage,const DeepCollectionEquality().hash(_personalityTags),gender,role,subscriptionLevel,accountStatus,voiceCommand,loading,updateLoading]);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'UserModel(userId: $userId, name: $name, deviceToken: $deviceToken, birthday: $birthday, videoCredits: $videoCredits, imageCredits: $imageCredits, emailId: $emailId, phoneNumber: $phoneNumber, interruptionsPerDay: $interruptionsPerDay, subscriptionType: $subscriptionType, onboardingStage: $onboardingStage, personalityTags: $personalityTags, gender: $gender, role: $role, subscriptionLevel: $subscriptionLevel, accountStatus: $accountStatus, voiceCommand: $voiceCommand, loading: $loading, updateLoading: $updateLoading)';
}


}

/// @nodoc
abstract mixin class _$UserModelCopyWith<$Res> implements $UserModelCopyWith<$Res> {
  factory _$UserModelCopyWith(_UserModel value, $Res Function(_UserModel) _then) = __$UserModelCopyWithImpl;
@override @useResult
$Res call({
 String? userId, String? name, String? deviceToken, String? birthday, int? videoCredits, int? imageCredits, String? emailId, String? phoneNumber, int? interruptionsPerDay, String? subscriptionType, String? onboardingStage, List<String>? personalityTags, String? gender, String? role, int? subscriptionLevel, String? accountStatus, String? voiceCommand, bool loading, bool updateLoading
});




}
/// @nodoc
class __$UserModelCopyWithImpl<$Res>
    implements _$UserModelCopyWith<$Res> {
  __$UserModelCopyWithImpl(this._self, this._then);

  final _UserModel _self;
  final $Res Function(_UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = freezed,Object? name = freezed,Object? deviceToken = freezed,Object? birthday = freezed,Object? videoCredits = freezed,Object? imageCredits = freezed,Object? emailId = freezed,Object? phoneNumber = freezed,Object? interruptionsPerDay = freezed,Object? subscriptionType = freezed,Object? onboardingStage = freezed,Object? personalityTags = freezed,Object? gender = freezed,Object? role = freezed,Object? subscriptionLevel = freezed,Object? accountStatus = freezed,Object? voiceCommand = freezed,Object? loading = null,Object? updateLoading = null,}) {
  return _then(_UserModel(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,deviceToken: freezed == deviceToken ? _self.deviceToken : deviceToken // ignore: cast_nullable_to_non_nullable
as String?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as String?,videoCredits: freezed == videoCredits ? _self.videoCredits : videoCredits // ignore: cast_nullable_to_non_nullable
as int?,imageCredits: freezed == imageCredits ? _self.imageCredits : imageCredits // ignore: cast_nullable_to_non_nullable
as int?,emailId: freezed == emailId ? _self.emailId : emailId // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,interruptionsPerDay: freezed == interruptionsPerDay ? _self.interruptionsPerDay : interruptionsPerDay // ignore: cast_nullable_to_non_nullable
as int?,subscriptionType: freezed == subscriptionType ? _self.subscriptionType : subscriptionType // ignore: cast_nullable_to_non_nullable
as String?,onboardingStage: freezed == onboardingStage ? _self.onboardingStage : onboardingStage // ignore: cast_nullable_to_non_nullable
as String?,personalityTags: freezed == personalityTags ? _self._personalityTags : personalityTags // ignore: cast_nullable_to_non_nullable
as List<String>?,gender: freezed == gender ? _self.gender : gender // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,subscriptionLevel: freezed == subscriptionLevel ? _self.subscriptionLevel : subscriptionLevel // ignore: cast_nullable_to_non_nullable
as int?,accountStatus: freezed == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String?,voiceCommand: freezed == voiceCommand ? _self.voiceCommand : voiceCommand // ignore: cast_nullable_to_non_nullable
as String?,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,updateLoading: null == updateLoading ? _self.updateLoading : updateLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
