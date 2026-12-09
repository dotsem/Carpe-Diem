// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_form_values.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaskFormValues {

 DateTime? get scheduledDate; DateTime? get deadline; String? get projectId; String? get blockedById; String? get parentId; List<String> get labelIds; List<String> get tagIds; TaskPlacement? get placement;
/// Create a copy of TaskFormValues
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskFormValuesCopyWith<TaskFormValues> get copyWith => _$TaskFormValuesCopyWithImpl<TaskFormValues>(this as TaskFormValues, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TaskFormValues;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskFormValues&&(identical(other.scheduledDate, _this.scheduledDate) || other.scheduledDate == _this.scheduledDate)&&(identical(other.deadline, _this.deadline) || other.deadline == _this.deadline)&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.blockedById, _this.blockedById) || other.blockedById == _this.blockedById)&&(identical(other.parentId, _this.parentId) || other.parentId == _this.parentId)&&const DeepCollectionEquality().equals(other.labelIds, _this.labelIds)&&const DeepCollectionEquality().equals(other.tagIds, _this.tagIds)&&(identical(other.placement, _this.placement) || other.placement == _this.placement));
}


@override
int get hashCode {
  final _this = this as TaskFormValues;
  return Object.hash(runtimeType,_this.scheduledDate,_this.deadline,_this.projectId,_this.blockedById,_this.parentId,const DeepCollectionEquality().hash(_this.labelIds),const DeepCollectionEquality().hash(_this.tagIds),_this.placement);
}

@override
String toString() {
  final _this = this as TaskFormValues;
  return 'TaskFormValues(scheduledDate: ${_this.scheduledDate}, deadline: ${_this.deadline}, projectId: ${_this.projectId}, blockedById: ${_this.blockedById}, parentId: ${_this.parentId}, labelIds: ${_this.labelIds}, tagIds: ${_this.tagIds}, placement: ${_this.placement})';
}


}

/// @nodoc
abstract mixin class $TaskFormValuesCopyWith<$Res>  {
  factory $TaskFormValuesCopyWith(TaskFormValues value, $Res Function(TaskFormValues) _then) = _$TaskFormValuesCopyWithImpl;
@useResult
$Res call({
 DateTime? scheduledDate, DateTime? deadline, String? projectId, String? blockedById, String? parentId, List<String> labelIds, List<String> tagIds, TaskPlacement? placement
});




}
/// @nodoc
class _$TaskFormValuesCopyWithImpl<$Res>
    implements $TaskFormValuesCopyWith<$Res> {
  _$TaskFormValuesCopyWithImpl(this._self, this._then);

  final TaskFormValues _self;
  final $Res Function(TaskFormValues) _then;

/// Create a copy of TaskFormValues
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? scheduledDate = freezed,Object? deadline = freezed,Object? projectId = freezed,Object? blockedById = freezed,Object? parentId = freezed,Object? labelIds = null,Object? tagIds = null,Object? placement = freezed,}) {
  return _then(TaskFormValues(
scheduledDate: freezed == scheduledDate ? _self.scheduledDate : scheduledDate // ignore: cast_nullable_to_non_nullable
as DateTime?,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as DateTime?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,blockedById: freezed == blockedById ? _self.blockedById : blockedById // ignore: cast_nullable_to_non_nullable
as String?,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as String?,labelIds: null == labelIds ? _self.labelIds : labelIds // ignore: cast_nullable_to_non_nullable
as List<String>,tagIds: null == tagIds ? _self.tagIds : tagIds // ignore: cast_nullable_to_non_nullable
as List<String>,placement: freezed == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as TaskPlacement?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskFormValues].
extension TaskFormValuesPatterns on TaskFormValues {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaskFormValues value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaskFormValues() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaskFormValues value)  $default,){
final _that = this;
switch (_that) {
case _TaskFormValues():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaskFormValues value)?  $default,){
final _that = this;
switch (_that) {
case _TaskFormValues() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime? scheduledDate,  DateTime? deadline,  String? projectId,  String? blockedById,  String? parentId,  List<String> labelIds,  List<String> tagIds,  TaskPlacement? placement)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaskFormValues() when $default != null:
return $default(_that.scheduledDate,_that.deadline,_that.projectId,_that.blockedById,_that.parentId,_that.labelIds,_that.tagIds,_that.placement);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime? scheduledDate,  DateTime? deadline,  String? projectId,  String? blockedById,  String? parentId,  List<String> labelIds,  List<String> tagIds,  TaskPlacement? placement)  $default,) {final _that = this;
switch (_that) {
case _TaskFormValues():
return $default(_that.scheduledDate,_that.deadline,_that.projectId,_that.blockedById,_that.parentId,_that.labelIds,_that.tagIds,_that.placement);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime? scheduledDate,  DateTime? deadline,  String? projectId,  String? blockedById,  String? parentId,  List<String> labelIds,  List<String> tagIds,  TaskPlacement? placement)?  $default,) {final _that = this;
switch (_that) {
case _TaskFormValues() when $default != null:
return $default(_that.scheduledDate,_that.deadline,_that.projectId,_that.blockedById,_that.parentId,_that.labelIds,_that.tagIds,_that.placement);case _:
  return null;

}
}

}

/// @nodoc


class _TaskFormValues extends TaskFormValues {
  const _TaskFormValues({this.scheduledDate, this.deadline, this.projectId, this.blockedById, this.parentId,  List<String> labelIds = const [],  List<String> tagIds = const [], this.placement}): _labelIds = labelIds,_tagIds = tagIds,super._();
  

@override final  DateTime? scheduledDate;
@override final  DateTime? deadline;
@override final  String? projectId;
@override final  String? blockedById;
@override final  String? parentId;
 final  List<String> _labelIds;
@override@JsonKey() List<String> get labelIds {
  if (_labelIds is EqualUnmodifiableListView) return _labelIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labelIds);
}

 final  List<String> _tagIds;
@override@JsonKey() List<String> get tagIds {
  if (_tagIds is EqualUnmodifiableListView) return _tagIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tagIds);
}

@override final  TaskPlacement? placement;

/// Create a copy of TaskFormValues
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaskFormValuesCopyWith<_TaskFormValues> get copyWith => __$TaskFormValuesCopyWithImpl<_TaskFormValues>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaskFormValues&&(identical(other.scheduledDate, scheduledDate) || other.scheduledDate == scheduledDate)&&(identical(other.deadline, deadline) || other.deadline == deadline)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.blockedById, blockedById) || other.blockedById == blockedById)&&(identical(other.parentId, parentId) || other.parentId == parentId)&&const DeepCollectionEquality().equals(other.labelIds, _labelIds)&&const DeepCollectionEquality().equals(other.tagIds, _tagIds)&&(identical(other.placement, placement) || other.placement == placement));
}


@override
int get hashCode {
    return Object.hash(runtimeType,scheduledDate,deadline,projectId,blockedById,parentId,const DeepCollectionEquality().hash(_labelIds),const DeepCollectionEquality().hash(_tagIds),placement);
}

@override
String toString() {
    return 'TaskFormValues(scheduledDate: $scheduledDate, deadline: $deadline, projectId: $projectId, blockedById: $blockedById, parentId: $parentId, labelIds: $labelIds, tagIds: $tagIds, placement: $placement)';
}


}

/// @nodoc
abstract mixin class _$TaskFormValuesCopyWith<$Res> implements $TaskFormValuesCopyWith<$Res> {
  factory _$TaskFormValuesCopyWith(_TaskFormValues value, $Res Function(_TaskFormValues) _then) = __$TaskFormValuesCopyWithImpl;
@override @useResult
$Res call({
 DateTime? scheduledDate, DateTime? deadline, String? projectId, String? blockedById, String? parentId, List<String> labelIds, List<String> tagIds, TaskPlacement? placement
});




}
/// @nodoc
class __$TaskFormValuesCopyWithImpl<$Res>
    implements _$TaskFormValuesCopyWith<$Res> {
  __$TaskFormValuesCopyWithImpl(this._self, this._then);

  final _TaskFormValues _self;
  final $Res Function(_TaskFormValues) _then;

/// Create a copy of TaskFormValues
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? scheduledDate = freezed,Object? deadline = freezed,Object? projectId = freezed,Object? blockedById = freezed,Object? parentId = freezed,Object? labelIds = null,Object? tagIds = null,Object? placement = freezed,}) {
  return _then(_TaskFormValues(
scheduledDate: freezed == scheduledDate ? _self.scheduledDate : scheduledDate // ignore: cast_nullable_to_non_nullable
as DateTime?,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as DateTime?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,blockedById: freezed == blockedById ? _self.blockedById : blockedById // ignore: cast_nullable_to_non_nullable
as String?,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as String?,labelIds: null == labelIds ? _self._labelIds : labelIds // ignore: cast_nullable_to_non_nullable
as List<String>,tagIds: null == tagIds ? _self._tagIds : tagIds // ignore: cast_nullable_to_non_nullable
as List<String>,placement: freezed == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as TaskPlacement?,
  ));
}


}

// dart format on
