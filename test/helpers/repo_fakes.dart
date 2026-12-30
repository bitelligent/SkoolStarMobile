import 'package:skoolzstar/data/mappers/feedback_mapper.dart';
import 'package:skoolzstar/data/models/class_group.dart';
import 'package:skoolzstar/data/models/feedback_model.dart';
import 'package:skoolzstar/data/models/homework_model.dart';
import 'package:skoolzstar/data/models/institute_model.dart';
import 'package:skoolzstar/data/models/app_notification.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/models/student_model.dart';
import 'package:skoolzstar/data/models/subject_model.dart';
import 'package:skoolzstar/data/models/user_model.dart';
import 'package:skoolzstar/data/repositories/attendance_repository.dart';
import 'package:skoolzstar/data/repositories/class_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_subjects_repository.dart';
import 'package:skoolzstar/data/repositories/homework_repository.dart';
import 'package:skoolzstar/data/repositories/institute_repository.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';
import 'package:skoolzstar/data/repositories/notifications_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/data/repositories/subject_repository.dart';
import 'package:skoolzstar/data/repositories/user_repository.dart';

/// Deliberately awkward data (long names, many items) so layout tests catch
/// text that doesn't fit.
final stressClasses = [
  for (var i = 1; i <= 4; i++)
    ClassGroup(
      id: '$i',
      name: 'Grade ${i + 6} - Section Alpha (Evening Batch)',
      studentCount: i,
    ),
];

const stressSubjects = [
  Subject(id: '1', name: 'Computer Science & Programming'),
  Subject(id: '2', name: 'English Literature'),
  Subject(id: '3', name: 'Mathematics'),
];

Session stressSession(String id, DateTime date, {String start = '09:00'}) =>
    Session(
      id: id,
      date: DateTime(date.year, date.month, date.day),
      startTime: start,
      endTime: '23:59',
      classIds: const ['1', '2', '3', '4'],
      subjectIds: const ['1', '2', '3'],
      teacherId: '3',
      occurrenceId: 1,
      scheduleId: 1,
    );

final stressStudents = [
  for (var i = 0; i < 12; i++)
    Student(
      id: '$i',
      firstName: 'Muhammad Abdul-Rahman$i',
      lastName: 'Al-Farsi Bin Abdullah',
      classGroupId: '${i % 4 + 1}',
    ),
];

class FakeInstitutes implements InstituteRepository {
  @override
  Future<InstituteInfo> getCurrent() async => const InstituteInfo(
    id: '8',
    name: 'International School of Languages & Academic Centre',
    type: 'TUITION CENTER',
  );
}

class FakeUsers implements UserRepository {
  @override
  Future<UserModel> getCurrentUser() async => const UserModel(
    id: '3',
    firstName: 'Muhammad Abdul-Rahman',
    lastName: 'Al-Farsi Bin Abdullah',
    email: 'a.very.long.teacher.email.address@some-long-school-domain.edu.pk',
  );

  @override
  Future<UserModel> updateProfile({
    required String firstName,
    required String lastName,
    String? currentPassword,
    String? newPassword,
  }) async => throw UnimplementedError();
}

class FakeSessionsRepo implements SessionRepository {
  FakeSessionsRepo(this.items);
  final List<Session> items;

  @override
  Future<List<Session>> getBetween(
    DateTime from,
    DateTime to, {
    bool refresh = false,
  }) async => items;

  @override
  Future<Session?> getById(String id) async =>
      items.where((s) => s.id == id).firstOrNull;
}

class FakeClassesRepo implements ClassRepository {
  @override
  Future<List<ClassGroup>> getAll() async => stressClasses;
}

class FakeSubjectsRepo implements SubjectRepository {
  @override
  Future<List<Subject>> getAll() async => stressSubjects;
}

/// The institute's feedback guidelines.
class FakeFeedbackGuidelines implements FeedbackGuidelinesRepository {
  FakeFeedbackGuidelines([this.titles = const []]);

  List<String> titles;
  Object? error;
  int calls = 0;

  @override
  Future<List<String>> getTitles({bool refresh = false}) async {
    calls++;
    if (error != null) throw error!;
    return titles;
  }
}

/// Subjects per student id; students not listed have none.
class FakeFeedbackSubjects implements FeedbackSubjectsRepository {
  FakeFeedbackSubjects([this.byStudent = const {}]);

  final Map<String, List<String>> byStudent;
  Object? error;
  final List<List<String>> calls = [];

  @override
  Future<List<Subject>> commonFor(Iterable<String> studentIds) async {
    calls.add(studentIds.toList());
    if (error != null) throw error!;
    final lists = [
      for (final id in studentIds)
        [
          for (final n in byStudent[id] ?? const <String>[])
            Subject(id: n, name: n),
        ],
    ];
    return commonSubjects(lists);
  }
}

class FakeNotificationsRepo implements NotificationsRepository {
  FakeNotificationsRepo([List<AppNotification>? items]) : items = items ?? [];

  List<AppNotification> items;
  Object? error;
  final List<String> marked = [];
  int allMarked = 0;
  int countCalls = 0;
  final List<({bool unreadOnly, int take})> listCalls = [];

  @override
  Future<List<AppNotification>> getNotifications({
    bool unreadOnly = false,
    int take = 50,
  }) async {
    listCalls.add((unreadOnly: unreadOnly, take: take));
    if (error != null) throw error!;
    return [
      for (final n in items)
        if (!unreadOnly || !n.isRead) n,
    ].take(take).toList();
  }

  @override
  Future<int> unreadCount() async {
    countCalls++;
    if (error != null) throw error!;
    return items.where((n) => !n.isRead).length;
  }

  @override
  Future<void> markRead(String id) async {
    if (error != null) throw error!;
    marked.add(id);
    items = [
      for (final n in items)
        if (n.id == id) n.copyWith(isRead: true) else n,
    ];
  }

  @override
  Future<int> markAllRead() async {
    if (error != null) throw error!;
    allMarked++;
    final n = items.where((x) => !x.isRead).length;
    items = [for (final x in items) x.copyWith(isRead: true)];
    return n;
  }
}

class FakeAttendanceRepo implements AttendanceRepository {
  @override
  Future<AttendanceSheet> getSheet(
    Session session,
    List<ClassGroup> classes,
  ) async => AttendanceSheet(
    students: stressStudents,
    statuses: {for (final s in stressStudents) s.id: 'unmarked'},
  );

  @override
  Future<void> submit(Session session, Map<String, String> statuses) async {}
}

class FakeHomeworkRepo implements HomeworkRepository {
  @override
  Uri? attachmentUrl(HomeworkAttachment attachment) => null;

  @override
  Future<Map<String, String>> attachmentHeaders() async => {};

  @override
  Future<List<Homework>> getForSession(Session session) async => [
    Homework(
      id: '1',
      sessionId: session.id,
      classId: '1',
      subjectId: '1',
      title: 'Chapter 3 - Algorithms and Flowcharts: practice worksheet',
      description:
          'Solve every question in the worksheet and upload a clear photo '
          'of your work before the deadline. Late work loses marks.',
      deadline: DateTime(2026, 12, 31, 23, 59),
      maxMarks: 100,
      assignedCount: 128,
      attachments: const [
        HomeworkAttachment(
          fileName: 'a-really-long-worksheet-file-name-final-v2.pdf',
          sizeKb: 2048,
          type: 'pdf',
          reference: '/uploads/x.pdf',
        ),
      ],
    ),
  ];

  @override
  Future<Homework> create(Session session, Homework draft) async => draft;

  @override
  Future<void> update(
    String id, {
    required String title,
    required String description,
    int? maxMarks,
  }) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Future<HomeworkAttachment> uploadAttachment({
    required String fileName,
    required List<int> bytes,
  }) => throw UnimplementedError();
}

class FakeFeedbackRepo implements FeedbackRepository {
  @override
  Future<List<FeedbackMessage>> getMessagesForSession(Session s) async => [];

  @override
  Future<List<AssignmentReview>> getReviews(
    Session session,
    List<Homework> homeworks,
  ) async => [];

  @override
  Future<FeedbackSendResult> sendMessage(
    Session session,
    FeedbackMessage draft,
  ) => throw UnimplementedError();

  @override
  Future<AssignmentReview> saveReview(AssignmentReview review) =>
      throw UnimplementedError();
}

/// Serves [items] in pages like the server; a sent row leaves the list.
class FakeMissingFeedbackRepo implements MissingFeedbackRepository {
  FakeMissingFeedbackRepo([List<MissingFeedback>? items]) : items = items ?? [];

  List<MissingFeedback> items;
  Object? listError;
  Object? sendError;
  final List<({DayRange range, String search, int page})> calls = [];
  final List<({String key, String message, bool isPositive})> sent = [];

  @override
  Future<MissingFeedbackPage> getPage({
    required DayRange range,
    String search = '',
    int page = 1,
    int pageSize = 25,
  }) async {
    calls.add((range: range, search: search, page: page));
    if (listError case final Exception e) throw e;
    final all = items
        .where(
          (i) => i.studentName.toLowerCase().contains(search.toLowerCase()),
        )
        .toList();
    return MissingFeedbackPage(
      items: all.skip((page - 1) * pageSize).take(pageSize).toList(),
      totalCount: all.length,
      hasNextPage: all.length > page * pageSize,
    );
  }

  @override
  Future<void> send(
    MissingFeedback item, {
    required String message,
    required bool isPositive,
  }) async {
    if (sendError case final Exception e) throw e;
    sent.add((key: item.key, message: message, isPositive: isPositive));
    items = items.where((i) => i.key != item.key).toList();
  }
}

MissingFeedback missingRow(
  int studentId, {
  int occurrenceId = 1201,
  String? name,
}) => MissingFeedback(
  occurrenceId: occurrenceId,
  studentId: studentId,
  studentName: name ?? 'Student $studentId',
  sessionDate: DateTime(2026, 12, 28),
  startTime: '15:22',
  endTime: '20:22',
  sessionLabel: 'Computer',
  daysPassed: 1,
  hoursPassed: 19,
);
