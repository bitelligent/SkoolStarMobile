import 'dart:convert';
import 'dart:typed_data';

import 'package:skoolzstar/core/config/attendance_status_config.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/utils/json_utils.dart';
import 'package:skoolzstar/data/mappers/chat_mapper.dart';
import 'package:skoolzstar/data/models/parent/child.dart';
import 'package:skoolzstar/data/models/parent/child_assignment.dart';
import 'package:skoolzstar/data/models/parent/child_attendance_record.dart';
import 'package:skoolzstar/data/models/parent/child_progress.dart';
import 'package:skoolzstar/data/models/parent/guardian_profile.dart';
import 'package:skoolzstar/data/models/parent/leave_request.dart';
import 'package:skoolzstar/data/models/parent/progress_report.dart';
import 'package:skoolzstar/data/models/parent/student_subject.dart';

/// `GET Users/my-children` rows. Rows without a student id are skipped.
List<Child> childrenFromJson(Object? json) => [
  for (final row in asObjects(json))
    if (row.intOrNull('studentId') != null)
      Child(
        id: row.str('studentId'),
        name: row.str('studentName', 'Student'),
        className: row.str('className'),
        sectionName: row.str('sectionName'),
        classId: row.strOrNull('classId'),
        isPrimaryGuardian: row.boolean('isPrimaryGuardian'),
      ),
];

/// `GET Students/{id}`: the signed-in student as the only "child".
Child studentFromJson(Object? json, {required String id}) {
  final row = json is Json ? json : const <String, dynamic>{};
  final fullName = [
    row.str('firstName'),
    row.str('lastName'),
  ].where((n) => n.isNotEmpty).join(' ');
  return Child(
    id: id,
    name:
        row.strOrNull('studentName') ??
        row.strOrNull('fullName') ??
        (fullName.isEmpty ? 'Student' : fullName),
    className: row.str('className'),
    sectionName: row.str('sectionName'),
    classId: row.strOrNull('classId'),
  );
}

DateTime? _dateOnly(Json j, List<String> keys) {
  for (final k in keys) {
    final d = j.dateOrNull(k);
    if (d != null) return DateTime(d.year, d.month, d.day);
  }
  return null;
}

/// `GET TeacherModule/children/attendance` rows, newest first.
List<ChildAttendanceRecord> attendanceFromJson(Object? json) {
  final records = <ChildAttendanceRecord>[];
  for (final row in asObjects(json)) {
    final date = _dateOnly(row, ['sessionDate', 'date']);
    final childId = row.strOrNull('studentId');
    if (date == null || childId == null) continue;
    records.add(
      ChildAttendanceRecord(
        childId: childId,
        date: date,
        status: AttendanceStatusConfig.fromId(
          row.intOrNull('statusId'),
          withExcused: true,
        ),
        className: row.str('className'),
        subjectName: row.str('subjectName'),
        startTime: hhmm(row.strOrNull('startTime')),
        endTime: hhmm(row.strOrNull('endTime')),
        remarks: row.strOrNull('remarks'),
        occurrenceId: row.strOrNull('scheduleOccurrencePublicId'),
      ),
    );
  }
  records.sort((a, b) {
    final c = b.date.compareTo(a.date);
    return c != 0 ? c : b.startTime.compareTo(a.startTime);
  });
  return records;
}

/// `GET TeacherModule/children/assignments` rows, latest deadline first.
List<ChildAssignment> assignmentsFromJson(Object? json) {
  final items = <ChildAssignment>[];
  for (final row in asObjects(json)) {
    final id = row.strOrNull('taskId');
    final title = row.strOrNull('title');
    final childId = row.strOrNull('studentId');
    final deadline = row.dateOrNull('deadline');
    if (id == null || title == null || childId == null || deadline == null) {
      continue;
    }
    items.add(
      ChildAssignment(
        id: id,
        childId: childId,
        title: title,
        deadline: deadline,
        description: row.str('description'),
        maxMarks: row.integer('maxMarks', 100),
        isCompleted: row.boolean('isCompleted'),
        // UTC on the wire, like every server time.
        completedAt: row.strOrNull('completedAt') == null
            ? null
            : parseServerTime(row['completedAt']),
        feedback: row.strOrNull('feedback'),
        marks: row.intOrNull('marks'),
        sessionDate: _dateOnly(row, ['sessionDate']),
        className: row.str('className'),
        subjectName: row.str('subjectName'),
        occurrenceId: row.strOrNull('scheduleOccurrencePublicId'),
      ),
    );
  }
  items.sort((a, b) => b.deadline.compareTo(a.deadline));
  return items;
}

/// Picks the signed-in parent from `StudentContactPersons/by-student/{id}`:
/// the person whose e-mail matches the login, else the primary guardian,
/// else just the e-mail.
GuardianProfile guardianFromJson(Object? json, {required String email}) {
  final people = asObjects(json);
  Json? match;
  for (final p in people) {
    if (p.str('email').toLowerCase() == email.toLowerCase()) {
      match = p;
      break;
    }
  }
  match ??= people.where((p) => p.boolean('isPrimaryGuardian')).firstOrNull;
  if (match == null) return GuardianProfile(name: '', email: email);
  return GuardianProfile(
    name: match.str('fullName'),
    email: match.str('email', email),
    relationship: match.str('relationship'),
    phone: match.str('phoneNumber'),
  );
}

/// One leave object (create / list item / cancel). `null` when it lacks the
/// fields needed to show it.
LeaveRequest? leaveFromJson(Object? json) {
  if (json is! Json) return null;
  final id = json.strOrNull('id');
  final start = _dateOnly(json, ['startDate']);
  final end = _dateOnly(json, ['endDate']);
  if (id == null || start == null || end == null) return null;
  return LeaveRequest(
    id: id,
    childId: json.str('studentId'),
    childName: json.str('studentName'),
    className: json.str('className'),
    startDate: start,
    endDate: end,
    durationDays: json.integer(
      'durationDays',
      LeaveRules.daysBetween(start, end),
    ),
    reason: json.str('reason'),
    status: LeaveStatus.fromId(json.intOrNull('statusId')),
    decisionReason: json.strOrNull('decisionReason'),
    submittedAt: json.dateOrNull('submittedAt')?.toLocal(),
    decidedAt: json.dateOrNull('decidedAt')?.toLocal(),
  );
}

/// `GET LeaveApplications/mine`: a paged envelope.
LeavePage leavePageFromJson(Object? json) {
  final map = json is Json ? json : const <String, dynamic>{};
  final items = [
    for (final row in asObjects(map['items'])) ?leaveFromJson(row),
  ];
  return LeavePage(
    items: items,
    pageNumber: map.integer('pageNumber', 1),
    totalCount: map.integer('totalCount', items.length),
    hasNextPage: map.boolean('hasNextPage'),
  );
}

/// `GET TeacherModule/children/progress`: one row per child; the row for
/// [childId] or `null`.
ChildProgress? progressFromJson(Object? json, {required String childId}) {
  for (final row in asObjects(json)) {
    if (row.strOrNull('studentId') != childId) continue;
    return ChildProgress(
      childId: childId,
      completedAssignments: row.integer('completedAssignments'),
      totalAssignments: row.integer('totalAssignments'),
      totalResults: row.integer('totalResults'),
      averageScore: (row['averageScore'] as num?)?.toDouble() ?? 0,
    );
  }
  return null;
}

/// `GET TeacherModule/children/results` rows of [childId], newest first.
List<ExamResult> resultsFromJson(Object? json, {required String childId}) {
  final results = [
    for (final row in asObjects(json))
      if (row.strOrNull('studentId') == childId &&
          row.strOrNull('examName') != null &&
          row['score'] is num)
        ExamResult(
          examId: row.str('examId', row.str('examName')),
          examName: row.str('examName'),
          score: (row['score'] as num).toDouble(),
          remarks: row.strOrNull('remarks'),
          createdAt: row.dateOrNull('createdAt'),
        ),
  ];
  results.sort(
    (a, b) =>
        (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
  );
  return results;
}

/// `GET Students/{id}/subjects`: `{ subjects: [...] }`. Rows without an id or
/// a name are skipped and a subject listed twice is kept once.
List<StudentSubject> studentSubjectsFromJson(Object? json) {
  final rows = json is Json ? json.objects('subjects') : asObjects(json);
  final byId = <String, StudentSubject>{};
  for (final row in rows) {
    final id = row.strOrNull('subjectId');
    final name = row.strOrNull('subjectName')?.trim();
    if (id == null || name == null || name.isEmpty) continue;
    byId.putIfAbsent(
      id,
      () => StudentSubject(
        id: id,
        name: name,
        groupName: row.str('groupName').trim(),
        isMandatory: row.boolean('isMandatory', fallback: true),
      ),
    );
  }
  return byId.values.toList();
}

/// `GET TeacherModule/children/progress-report/list`: the saved reports of
/// every subject for one period. A row with no notes in it is not a report
/// (nothing was shared yet) and is skipped.
List<ProgressReport> progressReportsFromJson(Object? json) {
  final rows = json is Json ? json.objects('items') : asObjects(json);
  return [
    for (final row in rows)
      if (_progressReport(row) case final report?) report,
  ];
}

ProgressReport? _progressReport(Json row) {
  // The notes sit in `report`; tolerate them being on the row itself.
  final body = row['report'] is Json ? row['report'] as Json : row;
  final report = ProgressReport(
    subjectId: row.str('subjectId'),
    subjectName: row.str('subjectName').trim(),
    title: row.str('reportTitle').trim(),
    periodLabel: row.str('periodLabel').trim(),
    feedbackCount: row.integer('feedbackCount'),
    assignmentCount: row.integer('assignmentCount'),
    whatWentWell: body.str('whatWentWell').trim(),
    nextFocus: body.str('nextFocus').trim(),
    parentSupport: _texts(body['parentSupport']),
    priorities: _texts(body['nextWeekPlan']),
  );
  return report.hasNotes ? report : null;
}

/// A list of tips (or a lone string) → trimmed, non-empty strings.
List<String> _texts(Object? value) => [
  for (final t in value is List ? value : [value])
    if (t != null && t.toString().trim().isNotEmpty) t.toString().trim(),
];

/// `GET TeacherModule/children/progress-report`. A reply without a readable
/// PDF is a [ParseException]: there is nothing to download.
ReportPdf reportPdfFromJson(Object? json) {
  if (json is! Json) throw const ParseException();
  final Uint8List bytes;
  try {
    bytes = base64Decode(json.str('pdfBase64').trim());
  } on FormatException {
    throw const ParseException();
  }
  if (bytes.isEmpty) throw const ParseException();
  return ReportPdf(
    bytes: bytes,
    fileName: json.str('fileName', 'progress_report.pdf'),
  );
}
