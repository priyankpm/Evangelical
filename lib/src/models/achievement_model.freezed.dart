// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'achievement_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AchievementModel {

 int? get id; String? get userId; int? get achievementId; DateTime? get createdAt; DateTime? get updatedAt; DateTime? get shownAt; AchievementData? get achievementData;
/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AchievementModelCopyWith<AchievementModel> get copyWith => _$AchievementModelCopyWithImpl<AchievementModel>(this as AchievementModel, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AchievementModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.achievementId, achievementId) || other.achievementId == achievementId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.shownAt, shownAt) || other.shownAt == shownAt)&&(identical(other.achievementData, achievementData) || other.achievementData == achievementData));
}


@override
int get hashCode => Object.hash(runtimeType,id,userId,achievementId,createdAt,updatedAt,shownAt,achievementData);

@override
String toString() {
  return 'AchievementModel(id: $id, userId: $userId, achievementId: $achievementId, createdAt: $createdAt, updatedAt: $updatedAt, shownAt: $shownAt, achievementData: $achievementData)';
}


}

/// @nodoc
abstract mixin class $AchievementModelCopyWith<$Res>  {
  factory $AchievementModelCopyWith(AchievementModel value, $Res Function(AchievementModel) _then) = _$AchievementModelCopyWithImpl;
@useResult
$Res call({
 int? id, String? userId, int? achievementId, DateTime? createdAt, DateTime? updatedAt, DateTime? shownAt, AchievementData? achievementData
});


$AchievementDataCopyWith<$Res>? get achievementData;

}
/// @nodoc
class _$AchievementModelCopyWithImpl<$Res>
    implements $AchievementModelCopyWith<$Res> {
  _$AchievementModelCopyWithImpl(this._self, this._then);

  final AchievementModel _self;
  final $Res Function(AchievementModel) _then;

/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? userId = freezed,Object? achievementId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? shownAt = freezed,Object? achievementData = freezed,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,achievementId: freezed == achievementId ? _self.achievementId : achievementId // ignore: cast_nullable_to_non_nullable
as int?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shownAt: freezed == shownAt ? _self.shownAt : shownAt // ignore: cast_nullable_to_non_nullable
as DateTime?,achievementData: freezed == achievementData ? _self.achievementData : achievementData // ignore: cast_nullable_to_non_nullable
as AchievementData?,
  ));
}
/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AchievementDataCopyWith<$Res>? get achievementData {
    if (_self.achievementData == null) {
    return null;
  }

  return $AchievementDataCopyWith<$Res>(_self.achievementData!, (value) {
    return _then(_self.copyWith(achievementData: value));
  });
}
}


/// Adds pattern-matching-related methods to [AchievementModel].
extension AchievementModelPatterns on AchievementModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AchievementModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AchievementModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AchievementModel value)  $default,){
final _that = this;
switch (_that) {
case _AchievementModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AchievementModel value)?  $default,){
final _that = this;
switch (_that) {
case _AchievementModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String? userId,  int? achievementId,  DateTime? createdAt,  DateTime? updatedAt,  DateTime? shownAt,  AchievementData? achievementData)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AchievementModel() when $default != null:
return $default(_that.id,_that.userId,_that.achievementId,_that.createdAt,_that.updatedAt,_that.shownAt,_that.achievementData);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String? userId,  int? achievementId,  DateTime? createdAt,  DateTime? updatedAt,  DateTime? shownAt,  AchievementData? achievementData)  $default,) {final _that = this;
switch (_that) {
case _AchievementModel():
return $default(_that.id,_that.userId,_that.achievementId,_that.createdAt,_that.updatedAt,_that.shownAt,_that.achievementData);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String? userId,  int? achievementId,  DateTime? createdAt,  DateTime? updatedAt,  DateTime? shownAt,  AchievementData? achievementData)?  $default,) {final _that = this;
switch (_that) {
case _AchievementModel() when $default != null:
return $default(_that.id,_that.userId,_that.achievementId,_that.createdAt,_that.updatedAt,_that.shownAt,_that.achievementData);case _:
  return null;

}
}

}

/// @nodoc


class _AchievementModel extends AchievementModel {
  const _AchievementModel({this.id, this.userId, this.achievementId, this.createdAt, this.updatedAt, this.shownAt, this.achievementData}): super._();
  

@override final  int? id;
@override final  String? userId;
@override final  int? achievementId;
@override final  DateTime? createdAt;
@override final  DateTime? updatedAt;
@override final  DateTime? shownAt;
@override final  AchievementData? achievementData;

/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AchievementModelCopyWith<_AchievementModel> get copyWith => __$AchievementModelCopyWithImpl<_AchievementModel>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AchievementModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.achievementId, achievementId) || other.achievementId == achievementId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.shownAt, shownAt) || other.shownAt == shownAt)&&(identical(other.achievementData, achievementData) || other.achievementData == achievementData));
}


@override
int get hashCode => Object.hash(runtimeType,id,userId,achievementId,createdAt,updatedAt,shownAt,achievementData);

@override
String toString() {
  return 'AchievementModel(id: $id, userId: $userId, achievementId: $achievementId, createdAt: $createdAt, updatedAt: $updatedAt, shownAt: $shownAt, achievementData: $achievementData)';
}


}

/// @nodoc
abstract mixin class _$AchievementModelCopyWith<$Res> implements $AchievementModelCopyWith<$Res> {
  factory _$AchievementModelCopyWith(_AchievementModel value, $Res Function(_AchievementModel) _then) = __$AchievementModelCopyWithImpl;
@override @useResult
$Res call({
 int? id, String? userId, int? achievementId, DateTime? createdAt, DateTime? updatedAt, DateTime? shownAt, AchievementData? achievementData
});


@override $AchievementDataCopyWith<$Res>? get achievementData;

}
/// @nodoc
class __$AchievementModelCopyWithImpl<$Res>
    implements _$AchievementModelCopyWith<$Res> {
  __$AchievementModelCopyWithImpl(this._self, this._then);

  final _AchievementModel _self;
  final $Res Function(_AchievementModel) _then;

/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? userId = freezed,Object? achievementId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? shownAt = freezed,Object? achievementData = freezed,}) {
  return _then(_AchievementModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,achievementId: freezed == achievementId ? _self.achievementId : achievementId // ignore: cast_nullable_to_non_nullable
as int?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shownAt: freezed == shownAt ? _self.shownAt : shownAt // ignore: cast_nullable_to_non_nullable
as DateTime?,achievementData: freezed == achievementData ? _self.achievementData : achievementData // ignore: cast_nullable_to_non_nullable
as AchievementData?,
  ));
}

/// Create a copy of AchievementModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AchievementDataCopyWith<$Res>? get achievementData {
    if (_self.achievementData == null) {
    return null;
  }

  return $AchievementDataCopyWith<$Res>(_self.achievementData!, (value) {
    return _then(_self.copyWith(achievementData: value));
  });
}
}

/// @nodoc
mixin _$AchievementData {

 int? get id; DateTime? get createdAt; String? get name; String? get iconUrl; bool? get active; int? get metricFeed; int? get metricSleep; int? get metricAppOpen; int? get metricPet; int? get metricChat; int? get metricReminders; int? get metricMemories; int? get metricDaysActive; int? get metricStreak; String? get forTask;
/// Create a copy of AchievementData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AchievementDataCopyWith<AchievementData> get copyWith => _$AchievementDataCopyWithImpl<AchievementData>(this as AchievementData, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AchievementData&&(identical(other.id, id) || other.id == id)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.name, name) || other.name == name)&&(identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl)&&(identical(other.active, active) || other.active == active)&&(identical(other.metricFeed, metricFeed) || other.metricFeed == metricFeed)&&(identical(other.metricSleep, metricSleep) || other.metricSleep == metricSleep)&&(identical(other.metricAppOpen, metricAppOpen) || other.metricAppOpen == metricAppOpen)&&(identical(other.metricPet, metricPet) || other.metricPet == metricPet)&&(identical(other.metricChat, metricChat) || other.metricChat == metricChat)&&(identical(other.metricReminders, metricReminders) || other.metricReminders == metricReminders)&&(identical(other.metricMemories, metricMemories) || other.metricMemories == metricMemories)&&(identical(other.metricDaysActive, metricDaysActive) || other.metricDaysActive == metricDaysActive)&&(identical(other.metricStreak, metricStreak) || other.metricStreak == metricStreak)&&(identical(other.forTask, forTask) || other.forTask == forTask));
}


@override
int get hashCode => Object.hash(runtimeType,id,createdAt,name,iconUrl,active,metricFeed,metricSleep,metricAppOpen,metricPet,metricChat,metricReminders,metricMemories,metricDaysActive,metricStreak,forTask);

@override
String toString() {
  return 'AchievementData(id: $id, createdAt: $createdAt, name: $name, iconUrl: $iconUrl, active: $active, metricFeed: $metricFeed, metricSleep: $metricSleep, metricAppOpen: $metricAppOpen, metricPet: $metricPet, metricChat: $metricChat, metricReminders: $metricReminders, metricMemories: $metricMemories, metricDaysActive: $metricDaysActive, metricStreak: $metricStreak, forTask: $forTask)';
}


}

/// @nodoc
abstract mixin class $AchievementDataCopyWith<$Res>  {
  factory $AchievementDataCopyWith(AchievementData value, $Res Function(AchievementData) _then) = _$AchievementDataCopyWithImpl;
@useResult
$Res call({
 int? id, DateTime? createdAt, String? name, String? iconUrl, bool? active, int? metricFeed, int? metricSleep, int? metricAppOpen, int? metricPet, int? metricChat, int? metricReminders, int? metricMemories, int? metricDaysActive, int? metricStreak, String? forTask
});




}
/// @nodoc
class _$AchievementDataCopyWithImpl<$Res>
    implements $AchievementDataCopyWith<$Res> {
  _$AchievementDataCopyWithImpl(this._self, this._then);

  final AchievementData _self;
  final $Res Function(AchievementData) _then;

/// Create a copy of AchievementData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? createdAt = freezed,Object? name = freezed,Object? iconUrl = freezed,Object? active = freezed,Object? metricFeed = freezed,Object? metricSleep = freezed,Object? metricAppOpen = freezed,Object? metricPet = freezed,Object? metricChat = freezed,Object? metricReminders = freezed,Object? metricMemories = freezed,Object? metricDaysActive = freezed,Object? metricStreak = freezed,Object? forTask = freezed,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,iconUrl: freezed == iconUrl ? _self.iconUrl : iconUrl // ignore: cast_nullable_to_non_nullable
as String?,active: freezed == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool?,metricFeed: freezed == metricFeed ? _self.metricFeed : metricFeed // ignore: cast_nullable_to_non_nullable
as int?,metricSleep: freezed == metricSleep ? _self.metricSleep : metricSleep // ignore: cast_nullable_to_non_nullable
as int?,metricAppOpen: freezed == metricAppOpen ? _self.metricAppOpen : metricAppOpen // ignore: cast_nullable_to_non_nullable
as int?,metricPet: freezed == metricPet ? _self.metricPet : metricPet // ignore: cast_nullable_to_non_nullable
as int?,metricChat: freezed == metricChat ? _self.metricChat : metricChat // ignore: cast_nullable_to_non_nullable
as int?,metricReminders: freezed == metricReminders ? _self.metricReminders : metricReminders // ignore: cast_nullable_to_non_nullable
as int?,metricMemories: freezed == metricMemories ? _self.metricMemories : metricMemories // ignore: cast_nullable_to_non_nullable
as int?,metricDaysActive: freezed == metricDaysActive ? _self.metricDaysActive : metricDaysActive // ignore: cast_nullable_to_non_nullable
as int?,metricStreak: freezed == metricStreak ? _self.metricStreak : metricStreak // ignore: cast_nullable_to_non_nullable
as int?,forTask: freezed == forTask ? _self.forTask : forTask // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AchievementData].
extension AchievementDataPatterns on AchievementData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AchievementData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AchievementData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AchievementData value)  $default,){
final _that = this;
switch (_that) {
case _AchievementData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AchievementData value)?  $default,){
final _that = this;
switch (_that) {
case _AchievementData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  DateTime? createdAt,  String? name,  String? iconUrl,  bool? active,  int? metricFeed,  int? metricSleep,  int? metricAppOpen,  int? metricPet,  int? metricChat,  int? metricReminders,  int? metricMemories,  int? metricDaysActive,  int? metricStreak,  String? forTask)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AchievementData() when $default != null:
return $default(_that.id,_that.createdAt,_that.name,_that.iconUrl,_that.active,_that.metricFeed,_that.metricSleep,_that.metricAppOpen,_that.metricPet,_that.metricChat,_that.metricReminders,_that.metricMemories,_that.metricDaysActive,_that.metricStreak,_that.forTask);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  DateTime? createdAt,  String? name,  String? iconUrl,  bool? active,  int? metricFeed,  int? metricSleep,  int? metricAppOpen,  int? metricPet,  int? metricChat,  int? metricReminders,  int? metricMemories,  int? metricDaysActive,  int? metricStreak,  String? forTask)  $default,) {final _that = this;
switch (_that) {
case _AchievementData():
return $default(_that.id,_that.createdAt,_that.name,_that.iconUrl,_that.active,_that.metricFeed,_that.metricSleep,_that.metricAppOpen,_that.metricPet,_that.metricChat,_that.metricReminders,_that.metricMemories,_that.metricDaysActive,_that.metricStreak,_that.forTask);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  DateTime? createdAt,  String? name,  String? iconUrl,  bool? active,  int? metricFeed,  int? metricSleep,  int? metricAppOpen,  int? metricPet,  int? metricChat,  int? metricReminders,  int? metricMemories,  int? metricDaysActive,  int? metricStreak,  String? forTask)?  $default,) {final _that = this;
switch (_that) {
case _AchievementData() when $default != null:
return $default(_that.id,_that.createdAt,_that.name,_that.iconUrl,_that.active,_that.metricFeed,_that.metricSleep,_that.metricAppOpen,_that.metricPet,_that.metricChat,_that.metricReminders,_that.metricMemories,_that.metricDaysActive,_that.metricStreak,_that.forTask);case _:
  return null;

}
}

}

/// @nodoc


class _AchievementData extends AchievementData {
  const _AchievementData({this.id, this.createdAt, this.name, this.iconUrl, this.active, this.metricFeed, this.metricSleep, this.metricAppOpen, this.metricPet, this.metricChat, this.metricReminders, this.metricMemories, this.metricDaysActive, this.metricStreak, this.forTask}): super._();
  

@override final  int? id;
@override final  DateTime? createdAt;
@override final  String? name;
@override final  String? iconUrl;
@override final  bool? active;
@override final  int? metricFeed;
@override final  int? metricSleep;
@override final  int? metricAppOpen;
@override final  int? metricPet;
@override final  int? metricChat;
@override final  int? metricReminders;
@override final  int? metricMemories;
@override final  int? metricDaysActive;
@override final  int? metricStreak;
@override final  String? forTask;

/// Create a copy of AchievementData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AchievementDataCopyWith<_AchievementData> get copyWith => __$AchievementDataCopyWithImpl<_AchievementData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AchievementData&&(identical(other.id, id) || other.id == id)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.name, name) || other.name == name)&&(identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl)&&(identical(other.active, active) || other.active == active)&&(identical(other.metricFeed, metricFeed) || other.metricFeed == metricFeed)&&(identical(other.metricSleep, metricSleep) || other.metricSleep == metricSleep)&&(identical(other.metricAppOpen, metricAppOpen) || other.metricAppOpen == metricAppOpen)&&(identical(other.metricPet, metricPet) || other.metricPet == metricPet)&&(identical(other.metricChat, metricChat) || other.metricChat == metricChat)&&(identical(other.metricReminders, metricReminders) || other.metricReminders == metricReminders)&&(identical(other.metricMemories, metricMemories) || other.metricMemories == metricMemories)&&(identical(other.metricDaysActive, metricDaysActive) || other.metricDaysActive == metricDaysActive)&&(identical(other.metricStreak, metricStreak) || other.metricStreak == metricStreak)&&(identical(other.forTask, forTask) || other.forTask == forTask));
}


@override
int get hashCode => Object.hash(runtimeType,id,createdAt,name,iconUrl,active,metricFeed,metricSleep,metricAppOpen,metricPet,metricChat,metricReminders,metricMemories,metricDaysActive,metricStreak,forTask);

@override
String toString() {
  return 'AchievementData(id: $id, createdAt: $createdAt, name: $name, iconUrl: $iconUrl, active: $active, metricFeed: $metricFeed, metricSleep: $metricSleep, metricAppOpen: $metricAppOpen, metricPet: $metricPet, metricChat: $metricChat, metricReminders: $metricReminders, metricMemories: $metricMemories, metricDaysActive: $metricDaysActive, metricStreak: $metricStreak, forTask: $forTask)';
}


}

/// @nodoc
abstract mixin class _$AchievementDataCopyWith<$Res> implements $AchievementDataCopyWith<$Res> {
  factory _$AchievementDataCopyWith(_AchievementData value, $Res Function(_AchievementData) _then) = __$AchievementDataCopyWithImpl;
@override @useResult
$Res call({
 int? id, DateTime? createdAt, String? name, String? iconUrl, bool? active, int? metricFeed, int? metricSleep, int? metricAppOpen, int? metricPet, int? metricChat, int? metricReminders, int? metricMemories, int? metricDaysActive, int? metricStreak, String? forTask
});




}
/// @nodoc
class __$AchievementDataCopyWithImpl<$Res>
    implements _$AchievementDataCopyWith<$Res> {
  __$AchievementDataCopyWithImpl(this._self, this._then);

  final _AchievementData _self;
  final $Res Function(_AchievementData) _then;

/// Create a copy of AchievementData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? createdAt = freezed,Object? name = freezed,Object? iconUrl = freezed,Object? active = freezed,Object? metricFeed = freezed,Object? metricSleep = freezed,Object? metricAppOpen = freezed,Object? metricPet = freezed,Object? metricChat = freezed,Object? metricReminders = freezed,Object? metricMemories = freezed,Object? metricDaysActive = freezed,Object? metricStreak = freezed,Object? forTask = freezed,}) {
  return _then(_AchievementData(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,iconUrl: freezed == iconUrl ? _self.iconUrl : iconUrl // ignore: cast_nullable_to_non_nullable
as String?,active: freezed == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool?,metricFeed: freezed == metricFeed ? _self.metricFeed : metricFeed // ignore: cast_nullable_to_non_nullable
as int?,metricSleep: freezed == metricSleep ? _self.metricSleep : metricSleep // ignore: cast_nullable_to_non_nullable
as int?,metricAppOpen: freezed == metricAppOpen ? _self.metricAppOpen : metricAppOpen // ignore: cast_nullable_to_non_nullable
as int?,metricPet: freezed == metricPet ? _self.metricPet : metricPet // ignore: cast_nullable_to_non_nullable
as int?,metricChat: freezed == metricChat ? _self.metricChat : metricChat // ignore: cast_nullable_to_non_nullable
as int?,metricReminders: freezed == metricReminders ? _self.metricReminders : metricReminders // ignore: cast_nullable_to_non_nullable
as int?,metricMemories: freezed == metricMemories ? _self.metricMemories : metricMemories // ignore: cast_nullable_to_non_nullable
as int?,metricDaysActive: freezed == metricDaysActive ? _self.metricDaysActive : metricDaysActive // ignore: cast_nullable_to_non_nullable
as int?,metricStreak: freezed == metricStreak ? _self.metricStreak : metricStreak // ignore: cast_nullable_to_non_nullable
as int?,forTask: freezed == forTask ? _self.forTask : forTask // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
