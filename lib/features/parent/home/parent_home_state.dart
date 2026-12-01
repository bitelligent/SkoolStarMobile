import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:skoolstar_teacher_module/core/utils/day_filter.dart';
import 'package:skoolstar_teacher_module/data/models/class_group.dart';
import 'package:skoolstar_teacher_module/data/models/parent/child.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/models/session_model.dart';
import 'package:skoolstar_teacher_module/data/models/subject_model.dart';
import 'package:skoolstar_teacher_module/features/parent/progress/progress_stats.dart';

part 'parent_home_state.freezed.dart';

enum ParentHomeView { month, agenda }

@freezed
sealed class ParentHomeState with _$ParentHomeState {
  const factory ParentHomeState.initial() = ParentHomeInitial;
  const factory ParentHomeState.loading() = ParentHomeLoading;
  const factory ParentHomeState.error(String message) = ParentHomeError;

  const factory ParentHomeState.loaded({
    required Child child,
    required List<Session> sessions,
    required List<Subject> subjects,
    required List<ClassGroup> classes,
    required DateTime focusDate,

    /// Progress figures for the stat tiles over the last 30 days. `null`
    /// when that part failed to load; [RatioStat.empty] when there is
    /// nothing to measure yet.
    RatioStat? attendanceStat,
    RatioStat? homeworkStat,
    RatioStat? scoreStat,

    /// Subjects the child studies, from the subjects endpoint. `null` when
    /// that could not be loaded; the cards then fall back to the subjects
    /// seen on the schedule.
    List<StudentSubject>? childSubjects,
    DateTime? selectedDate,
    @Default('') String query,
    @Default(defaultDayFilter) String dayFilter,
    @Default(<String>{}) Set<String> subjectFilterIds,
    @Default(<String>{}) Set<String> teacherFilterIds,
    @Default(ParentHomeView.agenda) ParentHomeView view,
  }) = ParentHomeLoaded;
}
