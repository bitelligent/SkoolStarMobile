// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'progress_report_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProgressReportState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProgressReportState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ProgressReportState()';
}


}

/// @nodoc
class $ProgressReportStateCopyWith<$Res>  {
$ProgressReportStateCopyWith(ProgressReportState _, $Res Function(ProgressReportState) __);
}


/// Adds pattern-matching-related methods to [ProgressReportState].
extension ProgressReportStatePatterns on ProgressReportState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ProgressReportLoading value)?  loading,TResult Function( ProgressReportError value)?  error,TResult Function( ProgressReportReady value)?  ready,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ProgressReportLoading() when loading != null:
return loading(_that);case ProgressReportError() when error != null:
return error(_that);case ProgressReportReady() when ready != null:
return ready(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ProgressReportLoading value)  loading,required TResult Function( ProgressReportError value)  error,required TResult Function( ProgressReportReady value)  ready,}){
final _that = this;
switch (_that) {
case ProgressReportLoading():
return loading(_that);case ProgressReportError():
return error(_that);case ProgressReportReady():
return ready(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ProgressReportLoading value)?  loading,TResult? Function( ProgressReportError value)?  error,TResult? Function( ProgressReportReady value)?  ready,}){
final _that = this;
switch (_that) {
case ProgressReportLoading() when loading != null:
return loading(_that);case ProgressReportError() when error != null:
return error(_that);case ProgressReportReady() when ready != null:
return ready(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  loading,TResult Function( String message)?  error,TResult Function( List<StudentSubject> subjects,  DateTime asOf,  Map<ReportPeriod, List<ProgressReport>> saved,  StudentSubject? subject,  ReportPeriod? period,  bool downloading,  String? failure)?  ready,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ProgressReportLoading() when loading != null:
return loading();case ProgressReportError() when error != null:
return error(_that.message);case ProgressReportReady() when ready != null:
return ready(_that.subjects,_that.asOf,_that.saved,_that.subject,_that.period,_that.downloading,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  loading,required TResult Function( String message)  error,required TResult Function( List<StudentSubject> subjects,  DateTime asOf,  Map<ReportPeriod, List<ProgressReport>> saved,  StudentSubject? subject,  ReportPeriod? period,  bool downloading,  String? failure)  ready,}) {final _that = this;
switch (_that) {
case ProgressReportLoading():
return loading();case ProgressReportError():
return error(_that.message);case ProgressReportReady():
return ready(_that.subjects,_that.asOf,_that.saved,_that.subject,_that.period,_that.downloading,_that.failure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  loading,TResult? Function( String message)?  error,TResult? Function( List<StudentSubject> subjects,  DateTime asOf,  Map<ReportPeriod, List<ProgressReport>> saved,  StudentSubject? subject,  ReportPeriod? period,  bool downloading,  String? failure)?  ready,}) {final _that = this;
switch (_that) {
case ProgressReportLoading() when loading != null:
return loading();case ProgressReportError() when error != null:
return error(_that.message);case ProgressReportReady() when ready != null:
return ready(_that.subjects,_that.asOf,_that.saved,_that.subject,_that.period,_that.downloading,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class ProgressReportLoading implements ProgressReportState {
  const ProgressReportLoading();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProgressReportLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ProgressReportState.loading()';
}


}




/// @nodoc


class ProgressReportError implements ProgressReportState {
  const ProgressReportError(this.message);
  

 final  String message;

/// Create a copy of ProgressReportState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProgressReportErrorCopyWith<ProgressReportError> get copyWith => _$ProgressReportErrorCopyWithImpl<ProgressReportError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProgressReportError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'ProgressReportState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $ProgressReportErrorCopyWith<$Res> implements $ProgressReportStateCopyWith<$Res> {
  factory $ProgressReportErrorCopyWith(ProgressReportError value, $Res Function(ProgressReportError) _then) = _$ProgressReportErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$ProgressReportErrorCopyWithImpl<$Res>
    implements $ProgressReportErrorCopyWith<$Res> {
  _$ProgressReportErrorCopyWithImpl(this._self, this._then);

  final ProgressReportError _self;
  final $Res Function(ProgressReportError) _then;

/// Create a copy of ProgressReportState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(ProgressReportError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class ProgressReportReady implements ProgressReportState {
  const ProgressReportReady({required final  List<StudentSubject> subjects, required this.asOf, required final  Map<ReportPeriod, List<ProgressReport>> saved, this.subject, this.period, this.downloading = false, this.failure}): _subjects = subjects,_saved = saved;
  

 final  List<StudentSubject> _subjects;
 List<StudentSubject> get subjects {
  if (_subjects is EqualUnmodifiableListView) return _subjects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subjects);
}

/// The day the period windows were worked out on.
 final  DateTime asOf;
/// What the server has saved, per period (every subject).
 final  Map<ReportPeriod, List<ProgressReport>> _saved;
/// What the server has saved, per period (every subject).
 Map<ReportPeriod, List<ProgressReport>> get saved {
  if (_saved is EqualUnmodifiableMapView) return _saved;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_saved);
}

/// `null` until the parent picks (or arrives with) a subject.
 final  StudentSubject? subject;
/// The period the parent tapped; see `activePeriod` for the one shown.
 final  ReportPeriod? period;
@JsonKey() final  bool downloading;
/// Why the last download failed.
 final  String? failure;

/// Create a copy of ProgressReportState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProgressReportReadyCopyWith<ProgressReportReady> get copyWith => _$ProgressReportReadyCopyWithImpl<ProgressReportReady>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProgressReportReady&&const DeepCollectionEquality().equals(other._subjects, _subjects)&&(identical(other.asOf, asOf) || other.asOf == asOf)&&const DeepCollectionEquality().equals(other._saved, _saved)&&(identical(other.subject, subject) || other.subject == subject)&&(identical(other.period, period) || other.period == period)&&(identical(other.downloading, downloading) || other.downloading == downloading)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_subjects),asOf,const DeepCollectionEquality().hash(_saved),subject,period,downloading,failure);

@override
String toString() {
  return 'ProgressReportState.ready(subjects: $subjects, asOf: $asOf, saved: $saved, subject: $subject, period: $period, downloading: $downloading, failure: $failure)';
}


}

/// @nodoc
abstract mixin class $ProgressReportReadyCopyWith<$Res> implements $ProgressReportStateCopyWith<$Res> {
  factory $ProgressReportReadyCopyWith(ProgressReportReady value, $Res Function(ProgressReportReady) _then) = _$ProgressReportReadyCopyWithImpl;
@useResult
$Res call({
 List<StudentSubject> subjects, DateTime asOf, Map<ReportPeriod, List<ProgressReport>> saved, StudentSubject? subject, ReportPeriod? period, bool downloading, String? failure
});




}
/// @nodoc
class _$ProgressReportReadyCopyWithImpl<$Res>
    implements $ProgressReportReadyCopyWith<$Res> {
  _$ProgressReportReadyCopyWithImpl(this._self, this._then);

  final ProgressReportReady _self;
  final $Res Function(ProgressReportReady) _then;

/// Create a copy of ProgressReportState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? subjects = null,Object? asOf = null,Object? saved = null,Object? subject = freezed,Object? period = freezed,Object? downloading = null,Object? failure = freezed,}) {
  return _then(ProgressReportReady(
subjects: null == subjects ? _self._subjects : subjects // ignore: cast_nullable_to_non_nullable
as List<StudentSubject>,asOf: null == asOf ? _self.asOf : asOf // ignore: cast_nullable_to_non_nullable
as DateTime,saved: null == saved ? _self._saved : saved // ignore: cast_nullable_to_non_nullable
as Map<ReportPeriod, List<ProgressReport>>,subject: freezed == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as StudentSubject?,period: freezed == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as ReportPeriod?,downloading: null == downloading ? _self.downloading : downloading // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
