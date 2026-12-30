// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'code_login_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CodeLoginState {

/// Address the code was sent to; `null` until the code step is open.
 String? get email; CodeLoginBusy get busy;/// Seconds until another code may be requested.
 int get resendIn;/// Codes sent so far. A change means the typed code is out of date.
 int get codesSent;/// Last failure; cleared when the next request starts.
 String? get error;
/// Create a copy of CodeLoginState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodeLoginStateCopyWith<CodeLoginState> get copyWith => _$CodeLoginStateCopyWithImpl<CodeLoginState>(this as CodeLoginState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodeLoginState&&(identical(other.email, email) || other.email == email)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.resendIn, resendIn) || other.resendIn == resendIn)&&(identical(other.codesSent, codesSent) || other.codesSent == codesSent)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,email,busy,resendIn,codesSent,error);

@override
String toString() {
  return 'CodeLoginState(email: $email, busy: $busy, resendIn: $resendIn, codesSent: $codesSent, error: $error)';
}


}

/// @nodoc
abstract mixin class $CodeLoginStateCopyWith<$Res>  {
  factory $CodeLoginStateCopyWith(CodeLoginState value, $Res Function(CodeLoginState) _then) = _$CodeLoginStateCopyWithImpl;
@useResult
$Res call({
 String? email, CodeLoginBusy busy, int resendIn, int codesSent, String? error
});




}
/// @nodoc
class _$CodeLoginStateCopyWithImpl<$Res>
    implements $CodeLoginStateCopyWith<$Res> {
  _$CodeLoginStateCopyWithImpl(this._self, this._then);

  final CodeLoginState _self;
  final $Res Function(CodeLoginState) _then;

/// Create a copy of CodeLoginState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = freezed,Object? busy = null,Object? resendIn = null,Object? codesSent = null,Object? error = freezed,}) {
  return _then(_self.copyWith(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as CodeLoginBusy,resendIn: null == resendIn ? _self.resendIn : resendIn // ignore: cast_nullable_to_non_nullable
as int,codesSent: null == codesSent ? _self.codesSent : codesSent // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CodeLoginState].
extension CodeLoginStatePatterns on CodeLoginState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CodeLoginState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CodeLoginState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CodeLoginState value)  $default,){
final _that = this;
switch (_that) {
case _CodeLoginState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CodeLoginState value)?  $default,){
final _that = this;
switch (_that) {
case _CodeLoginState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? email,  CodeLoginBusy busy,  int resendIn,  int codesSent,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CodeLoginState() when $default != null:
return $default(_that.email,_that.busy,_that.resendIn,_that.codesSent,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? email,  CodeLoginBusy busy,  int resendIn,  int codesSent,  String? error)  $default,) {final _that = this;
switch (_that) {
case _CodeLoginState():
return $default(_that.email,_that.busy,_that.resendIn,_that.codesSent,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? email,  CodeLoginBusy busy,  int resendIn,  int codesSent,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _CodeLoginState() when $default != null:
return $default(_that.email,_that.busy,_that.resendIn,_that.codesSent,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _CodeLoginState extends CodeLoginState {
  const _CodeLoginState({this.email, this.busy = CodeLoginBusy.none, this.resendIn = 0, this.codesSent = 0, this.error}): super._();
  

/// Address the code was sent to; `null` until the code step is open.
@override final  String? email;
@override@JsonKey() final  CodeLoginBusy busy;
/// Seconds until another code may be requested.
@override@JsonKey() final  int resendIn;
/// Codes sent so far. A change means the typed code is out of date.
@override@JsonKey() final  int codesSent;
/// Last failure; cleared when the next request starts.
@override final  String? error;

/// Create a copy of CodeLoginState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodeLoginStateCopyWith<_CodeLoginState> get copyWith => __$CodeLoginStateCopyWithImpl<_CodeLoginState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodeLoginState&&(identical(other.email, email) || other.email == email)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.resendIn, resendIn) || other.resendIn == resendIn)&&(identical(other.codesSent, codesSent) || other.codesSent == codesSent)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,email,busy,resendIn,codesSent,error);

@override
String toString() {
  return 'CodeLoginState(email: $email, busy: $busy, resendIn: $resendIn, codesSent: $codesSent, error: $error)';
}


}

/// @nodoc
abstract mixin class _$CodeLoginStateCopyWith<$Res> implements $CodeLoginStateCopyWith<$Res> {
  factory _$CodeLoginStateCopyWith(_CodeLoginState value, $Res Function(_CodeLoginState) _then) = __$CodeLoginStateCopyWithImpl;
@override @useResult
$Res call({
 String? email, CodeLoginBusy busy, int resendIn, int codesSent, String? error
});




}
/// @nodoc
class __$CodeLoginStateCopyWithImpl<$Res>
    implements _$CodeLoginStateCopyWith<$Res> {
  __$CodeLoginStateCopyWithImpl(this._self, this._then);

  final _CodeLoginState _self;
  final $Res Function(_CodeLoginState) _then;

/// Create a copy of CodeLoginState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = freezed,Object? busy = null,Object? resendIn = null,Object? codesSent = null,Object? error = freezed,}) {
  return _then(_CodeLoginState(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as CodeLoginBusy,resendIn: null == resendIn ? _self.resendIn : resendIn // ignore: cast_nullable_to_non_nullable
as int,codesSent: null == codesSent ? _self.codesSent : codesSent // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
