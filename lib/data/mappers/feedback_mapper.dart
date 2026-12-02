import 'package:skoolstar_teacher_module/core/utils/json_utils.dart';
import 'package:skoolstar_teacher_module/data/models/feedback_model.dart';
import 'package:skoolstar_teacher_module/data/models/subject_model.dart';

/// Tolerant mapping for `TeacherModule/feedback/conversations` rows (the live
/// server had none when this was written).
FeedbackMessage? feedbackFromConversation(Json j, {required String sessionId}) {
  final id = j.strOrNull('feedbackId') ?? j.strOrNull('id');
  final message = j.strOrNull('content') ?? j.strOrNull('message');
  final studentId = j.strOrNull('studentId');
  if (id == null || message == null || studentId == null) return null;
  return FeedbackMessage(
    id: id,
    sessionId: sessionId,
    studentIds: [studentId],
    message: message,
    isPositive: j.boolean('isPositive', fallback: true),
    sentAt: j.dateOrNull('createdAt') ?? j.dateOrNull('sentAt'),
  );
}

/// `feedback/task/{id}/students` rows that have been graded.
AssignmentReview? reviewFromTaskStudent(
  Json j, {
  required String sessionId,
  required String taskId,
}) {
  final studentId = j.strOrNull('studentId');
  final marks = j.intOrNull('marks');
  if (studentId == null || marks == null) return null;
  return AssignmentReview(
    id: '${taskId}_$studentId',
    sessionId: sessionId,
    homeworkId: taskId,
    studentId: studentId,
    marks: marks,
    reviewText: j.str('review'),
    reviewedAt: j.dateOrNull('completedAt'),
  );
}

/// `weekly-feedback-report/subjects` rows. Feedback is tagged with the
/// subject *name*; the id is only used by the weekly report.
List<Subject> feedbackSubjectsFromJson(Object? json) => [
  for (final row in asObjects(json))
    if (row.strOrNull('subjectName') != null)
      Subject(
        id: row.str('subjectId', row.str('subjectName')),
        name: row.str('subjectName').trim(),
      ),
];

/// Subjects present for every student, matched by id (equal names in
/// different classes are different subjects), sorted by name.
List<Subject> commonSubjects(List<List<Subject>> perStudent) {
  if (perStudent.isEmpty) return const [];
  final shared = perStudent.first.map((s) => s.id).toSet();
  for (final list in perStudent.skip(1)) {
    shared.retainAll(list.map((s) => s.id));
  }
  final seen = <String>{};
  return [
    for (final s in perStudent.first)
      if (shared.contains(s.id) && seen.add(s.id)) s,
  ]..sort((a, b) => a.name.compareTo(b.name));
}

/// `GET Schools/{id}/subject-feedback-guidelines`: the guideline titles, in the
/// order the school set them. Accepts a plain list of titles or of objects
/// (`title` / `name`), optionally inside a wrapper object. Blank, switched-off
/// and repeated titles are dropped.
List<String> feedbackGuidelinesFromJson(Object? json) {
  final rows = json is Json
      ? (const [
              'guidelines',
              'items',
              'titles',
              'data',
            ].map((k) => json[k]).whereType<List<Object?>>().firstOrNull ??
            const <Object?>[])
      : json is List
      ? json
      : const <Object?>[];
  final seen = <String>{};
  final titles = <String>[];
  for (final row in rows) {
    final title = switch (row) {
      final String s => s,
      final Json j when j.boolean('isActive', fallback: true) =>
        j.strOrNull('title') ??
            j.strOrNull('name') ??
            j.strOrNull('guidelineTitle') ??
            '',
      _ => '',
    }.trim();
    if (title.isNotEmpty && seen.add(title.toLowerCase())) titles.add(title);
  }
  return titles;
}
