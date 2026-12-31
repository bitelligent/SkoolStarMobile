// Invented data for the App Store screenshots: a fictional tuition centre,
// one parent and two children. Every date is relative to "now", so the app
// always shows a believable current week. No real people or accounts.
import 'package:http/http.dart' as http;

typedef _Json = Map<String, Object?>;

class _Teacher {
  const _Teacher(this.id, this.name, this.userId);
  final int id;
  final String name;
  final String userId;
}

class _Subject {
  const _Subject(this.id, this.name, this.teacher);
  final int id;
  final String name;
  final _Teacher teacher;
}

/// One weekly slot: weekday (1 = Mon), start / end "HH:mm".
class _Slot {
  const _Slot(this.weekday, this.start, this.end, this.subject);
  final int weekday;
  final String start;
  final String end;
  final _Subject subject;
}

class _Kid {
  const _Kid({
    required this.id,
    required this.name,
    required this.className,
    required this.classId,
    required this.subjects,
    required this.timetable,
  });
  final int id;
  final String name;
  final String className;
  final int classId;
  final List<_Subject> subjects;
  final List<_Slot> timetable;
}

const _hughes = _Teacher(31, 'Daniel Hughes', 'u-hughes');
const _sharma = _Teacher(32, 'Priya Sharma', 'u-sharma');
const _bennett = _Teacher(33, 'Olivia Bennett', 'u-bennett');
const _walker = _Teacher(34, 'Tom Walker', 'u-walker');

const _maths = _Subject(201, 'Mathematics', _hughes);
const _english = _Subject(202, 'English', _sharma);
const _science = _Subject(203, 'Science', _bennett);
const _englishLit = _Subject(204, 'English Literature', _sharma);
const _chemistry = _Subject(205, 'Chemistry', _bennett);
const _physics = _Subject(206, 'Physics', _walker);

const _emily = _Kid(
  id: 101,
  name: 'Emily Carter',
  className: 'Year 9',
  classId: 9,
  subjects: [_maths, _english, _science],
  timetable: [
    _Slot(1, '16:00', '17:00', _maths),
    _Slot(2, '16:30', '17:30', _english),
    _Slot(4, '16:00', '17:00', _science),
    _Slot(6, '10:00', '11:00', _maths),
    _Slot(6, '11:15', '12:15', _english),
  ],
);

const _james = _Kid(
  id: 102,
  name: 'James Carter',
  className: 'Year 11',
  classId: 11,
  subjects: [_maths, _englishLit, _chemistry, _physics],
  timetable: [
    _Slot(1, '17:15', '18:30', _maths),
    _Slot(3, '17:00', '18:00', _chemistry),
    _Slot(5, '17:00', '18:00', _englishLit),
    _Slot(6, '12:30', '13:30', _physics),
  ],
);

const _kids = [_emily, _james];
const _instituteId = 21;
const _instituteName = 'Riverside Tuition Centre';
const _parentUserId = 'u-parent';
const _parentName = 'Sarah Carter';
const _parentEmail = 'sarah.carter@example.com';

class DemoData {
  DemoData(DateTime now) : _today = DateTime(now.year, now.month, now.day);

  static const Object unknown = Object();

  final DateTime _today;

  /// `--dart-define=DEMO_ROLE=student` signs in as Emily instead.
  static const bool _asStudent =
      String.fromEnvironment('DEMO_ROLE') == 'student';

  _Json get context => _asStudent
      ? const {
          'contextKey': 'Student:101',
          'role': 'Student',
          'clientId': 4,
          'clientName': _instituteName,
          'instituteId': _instituteId,
          'instituteName': _instituteName,
          'studentId': 101,
        }
      : const {
          'contextKey': 'Parent:501',
          'role': 'Parent',
          'clientId': 4,
          'clientName': _instituteName,
          'instituteId': _instituteId,
          'instituteName': _instituteName,
          'guardianId': 501,
        };

  // ── Helpers ────────────────────────────────────────────────────────────

  DateTime _day(int offset) =>
      DateTime(_today.year, _today.month, _today.day + offset);

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}T00:00:00';

  /// A local wall-clock moment [daysAgo] days back, sent as UTC like the API.
  String _at(int daysAgo, int hour, int minute) => DateTime(
    _today.year,
    _today.month,
    _today.day - daysAgo,
    hour,
    minute,
  ).toUtc().toIso8601String();

  static String _hm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}:00';

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  _Kid? _kid(String? id) => _kids.where((k) => '${k.id}' == id).firstOrNull;

  // ── Router ─────────────────────────────────────────────────────────────

  Object? respond(http.BaseRequest request) {
    final path = request.url.path;
    final q = request.url.queryParameters;
    if (request.method != 'GET') return const <String, Object?>{};

    final occurrences = RegExp(
      r'^/api/Schedules/occurrences/student/(\d+)$',
    ).firstMatch(path);
    if (occurrences != null) {
      return _occurrences(
        _kid(occurrences[1]),
        DateTime.parse(q['from']!),
        DateTime.parse(q['to']!),
      );
    }
    final subjects = RegExp(r'^/api/Students/(\d+)/subjects$').firstMatch(path);
    if (subjects != null) return _subjectsOf(_kid(subjects[1]));
    final contacts = RegExp(
      r'^/api/StudentContactPersons/by-student/\d+$',
    ).firstMatch(path);
    if (contacts != null) return _guardians;
    final dm = RegExp(r'^/api/Chat/threads/(\d+)/messages$').firstMatch(path);
    if (dm != null) return _directMessages(int.parse(dm[1]!));
    if (RegExp(r'^/api/Schools/\d+/branding$').hasMatch(path)) {
      // No colours: the app's default SkoolzStar look.
      return const {'brandName': _instituteName, 'allowCustomBranding': true};
    }

    return switch (path) {
      '/api/Users/my-children' => _children,
      '/api/Students/101' => _children.first,
      '/api/Users/my-contexts' => [context],
      '/api/Users/manage/info' => const {
        'email': _asStudent ? 'emily.carter@example.com' : _parentEmail,
        'fullName': _asStudent ? 'Emily Carter' : _parentName,
      },
      '/api/TeacherModule/children/attendance' => _attendance(q['studentId']),
      '/api/TeacherModule/children/assignments' => _assignments(
        q['studentId'],
      ),
      '/api/TeacherModule/children/progress' => _progress,
      '/api/TeacherModule/children/results' => _results,
      '/api/TeacherModule/children/progress-report/subjects' => _subjectsOf(
        _kid(q['studentId']),
      ),
      '/api/TeacherModule/children/progress-report/list' => _reports(
        q['studentId'],
        q['period'],
      ),
      '/api/TeacherModule/feedback/conversations' => _feedback(q['studentId']),
      '/api/Chat/threads' => _threads,
      '/api/Notifications' => _notifications,
      '/api/Notifications/unread-count' => const {'count': 2},
      '/api/LeaveApplications/mine' => const {
        'items': <Object>[],
        'pageNumber': 1,
        'totalCount': 0,
        'hasNextPage': false,
      },
      _ => unknown,
    };
  }

  // ── Children / guardian ────────────────────────────────────────────────

  List<_Json> get _children => [
    for (final k in _kids)
      {
        'studentId': k.id,
        'studentName': k.name,
        'className': k.className,
        'sectionName': '',
        'classId': k.classId,
        'isPrimaryGuardian': true,
      },
  ];

  List<_Json> get _guardians => const [
    {
      'fullName': _parentName,
      'email': _parentEmail,
      'relationship': 'Mother',
      'phoneNumber': '+44 7700 900418',
      'isPrimaryGuardian': true,
    },
  ];

  _Json _subjectsOf(_Kid? kid) => {
    'subjects': [
      for (final s in kid?.subjects ?? const <_Subject>[])
        {
          'subjectId': s.id,
          'subjectName': s.name,
          'groupName': '',
          'isMandatory': true,
        },
    ],
  };

  // ── Schedule & attendance ──────────────────────────────────────────────

  /// Timetable slots of [kid] between [from] and [to].
  List<({DateTime date, int start, int end, _Subject subject})> _slots(
    _Kid kid,
    DateTime from,
    DateTime to,
  ) {
    final out = <({DateTime date, int start, int end, _Subject subject})>[];
    for (
      var d = DateTime(from.year, from.month, from.day);
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      // Half-term week off, like a real centre.
      if (d.isAfter(_day(-50)) && d.isBefore(_day(-42))) continue;
      for (final s in kid.timetable) {
        if (s.weekday == d.weekday) {
          out.add((
            date: d,
            start: _minutes(s.start),
            end: _minutes(s.end),
            subject: s.subject,
          ));
        }
      }
    }
    return out;
  }

  List<_Json> _occurrences(_Kid? kid, DateTime from, DateTime to) {
    if (kid == null) return const [];
    return [
      for (final s in _slots(kid, from, to))
        {
          'id': _occurrenceId(kid, s.date, s.start),
          'publicId':
              'occ-${kid.id}-${_date(s.date).substring(0, 10)}-${s.start}',
          'sessionDate': _date(s.date),
          'startTime': _hm(s.start),
          'endTime': _hm(s.end),
          'classId': kid.classId,
          'className': kid.className,
          'status': 0,
          'classScheduleId': kid.classId * 10 + s.subject.id % 10,
          'isBreak': false,
          'teacherSubjects': [
            {
              'teacherId': s.subject.teacher.id,
              'teacherName': s.subject.teacher.name,
              'subjectId': s.subject.id,
              'subjectName': s.subject.name,
            },
          ],
        },
    ];
  }

  static int _occurrenceId(_Kid kid, DateTime d, int start) =>
      kid.id * 1000000 + d.month * 10000 + d.day * 100 + start ~/ 15;

  List<_Json> _attendance(String? studentId) {
    final kids = studentId == null ? _kids : [?_kid(studentId)];
    final rows = <_Json>[];
    for (final kid in kids) {
      final past = _slots(kid, _day(-75), _day(-1));
      for (var i = 0; i < past.length; i++) {
        final s = past[i];
        final fromEnd = past.length - 1 - i;
        // A realistic record: one late arrival, one excused absence.
        final (status, remarks) = switch ((kid.id, fromEnd)) {
          (101, 2) => (3, 'Bus delay'),
          (101, 19) => (2, null),
          (102, 9) => (4, 'Dentist appointment'),
          (102, 23) => (3, null),
          _ => (1, null),
        };
        rows.add({
          'sessionDate': _date(s.date),
          'studentId': kid.id,
          'statusId': status,
          'className': kid.className,
          'subjectName': s.subject.name,
          'startTime': _hm(s.start),
          'endTime': _hm(s.end),
          'remarks': remarks,
          'scheduleOccurrencePublicId':
              'occ-${kid.id}-${_date(s.date).substring(0, 10)}-${s.start}',
        });
      }
    }
    return rows;
  }

  // ── Homework ───────────────────────────────────────────────────────────

  List<_Json> _assignments(String? studentId) {
    _Json hw(
      _Kid kid,
      String id,
      _Subject subject,
      String title,
      String description, {
      required int dueIn,
      int max = 20,
      int? marks,
      int? doneDaysAgo,
      String? feedback,
    }) => {
      'taskId': id,
      'title': title,
      'studentId': kid.id,
      'deadline': _date(_day(dueIn)).replaceFirst('T00:00:00', 'T18:00:00'),
      'description': description,
      'maxMarks': max,
      'isCompleted': doneDaysAgo != null,
      'completedAt': doneDaysAgo == null ? null : _at(doneDaysAgo, 19, 20),
      'feedback': feedback,
      'marks': marks,
      'sessionDate': _date(_day(dueIn - 7)),
      'className': kid.className,
      'subjectName': subject.name,
    };

    final all = [
      hw(
        _emily,
        'hw-e1',
        _maths,
        'Quadratic graphs: practice sheet',
        'Plot y = x² − 4x + 3 and the two graphs on the sheet. Mark the '
            'roots and the turning point of each.',
        dueIn: 2,
      ),
      hw(
        _emily,
        'hw-e2',
        _english,
        'Persuasive letter to the local council',
        'Write a one-page letter arguing for a new cycle lane near school. '
            'Use at least three persuasive techniques from today’s lesson.',
        dueIn: 4,
      ),
      hw(
        _emily,
        'hw-e3',
        _science,
        'Photosynthesis worksheet',
        'Label the leaf diagram and complete the word equation.',
        dueIn: -3,
        doneDaysAgo: 4,
        marks: 18,
        feedback:
            'Lovely labelled diagram and a clear word equation. Well done!',
      ),
      hw(
        _emily,
        'hw-e4',
        _maths,
        'Simultaneous equations',
        'Questions 1–12 from the elimination method sheet.',
        dueIn: -6,
        doneDaysAgo: 7,
        marks: 19,
        feedback: 'Excellent — accurate working on every question.',
      ),
      hw(
        _emily,
        'hw-e5',
        _english,
        'Of Mice and Men: chapter 3 summary',
        'Summarise chapter 3 in 200 words and pick two key quotations.',
        dueIn: -10,
        doneDaysAgo: 11,
        marks: 15,
        feedback: 'Good summary. Explain why your quotations matter.',
      ),
      hw(
        _emily,
        'hw-e6',
        _science,
        'Balancing chemical equations',
        'Balance the ten equations on the worksheet.',
        dueIn: -13,
        doneDaysAgo: 14,
        marks: 16,
      ),
      hw(
        _emily,
        'hw-e7',
        _maths,
        'Fractions and percentages',
        'Mixed practice: questions 1–20.',
        dueIn: -17,
        doneDaysAgo: 18,
        marks: 17,
      ),
      hw(
        _james,
        'hw-j1',
        _maths,
        'Past paper: Paper 2 (Calculator)',
        'Complete the full paper in 90 minutes under exam conditions.',
        dueIn: 3,
        max: 80,
      ),
      hw(
        _james,
        'hw-j2',
        _englishLit,
        'An Inspector Calls: essay plan',
        'Plan an answer on how Priestley presents Mr Birling. Bullet points '
            'are fine.',
        dueIn: 5,
      ),
      hw(
        _james,
        'hw-j3',
        _chemistry,
        'Rates of reaction: practical write-up',
        'Write up the marble chips experiment with a results table and graph.',
        dueIn: -2,
        doneDaysAgo: 3,
        max: 30,
        marks: 26,
        feedback: 'Very clear method and a well-drawn graph.',
      ),
      hw(
        _james,
        'hw-j4',
        _physics,
        'Forces and motion: exam questions',
        'Answer the six-mark questions from the booklet.',
        dueIn: -8,
        doneDaysAgo: 9,
        max: 30,
        marks: 24,
      ),
      hw(
        _james,
        'hw-j5',
        _maths,
        'Quadratic formula',
        'Questions 1–15. Show every step.',
        dueIn: -12,
        doneDaysAgo: 13,
        max: 50,
        marks: 44,
      ),
    ];
    return studentId == null
        ? all
        : all.where((a) => '${a['studentId']}' == studentId).toList();
  }

  List<_Json> get _progress => [
    {
      'studentId': _emily.id,
      'completedAssignments': 5,
      'totalAssignments': 7,
      'totalResults': 3,
      'averageScore': 82.4,
    },
    {
      'studentId': _james.id,
      'completedAssignments': 3,
      'totalAssignments': 5,
      'totalResults': 3,
      'averageScore': 78.6,
    },
  ];

  List<_Json> get _results => [
    for (final (kid, exam, score, remarks, daysAgo) in [
      (_emily, 'Autumn assessment: Mathematics', 86, 'Strong algebra', 20),
      (_emily, 'Autumn assessment: English', 78, 'Great vocabulary', 22),
      (_emily, 'Autumn assessment: Science', 81, null, 24),
      (_james, 'November mock: Mathematics', 79, 'On track for grade 7', 14),
      (_james, 'November mock: Chemistry', 74, null, 16),
      (_james, 'November mock: English Literature', 71, null, 18),
    ])
      {
        'studentId': kid.id,
        'examId': '${kid.id}-$daysAgo',
        'examName': exam,
        'score': score,
        'remarks': remarks,
        'createdAt': _at(daysAgo, 12, 0),
      },
  ];

  // ── Progress reports ───────────────────────────────────────────────────

  _Json _reports(String? studentId, String? period) {
    final kid = _kid(studentId);
    if (kid == null) return const {'items': <Object>[]};
    final weekly = period == 'Weekly';
    _Json report(
      _Subject s,
      String well,
      String next,
      List<String> tips,
      List<String> plan,
    ) => {
      'subjectId': s.id,
      'subjectName': s.name,
      'reportTitle': '${s.name} progress',
      'periodLabel': weekly ? 'This week' : 'This month',
      'feedbackCount': weekly ? 2 : 6,
      'assignmentCount': weekly ? 1 : 4,
      'report': {
        'whatWentWell': well,
        'nextFocus': next,
        'parentSupport': tips,
        'nextWeekPlan': plan,
      },
    };
    if (kid == _emily) {
      return {
        'items': [
          report(
            _maths,
            'Emily now solves simultaneous equations confidently and '
                'explains her method clearly to the group.',
            'Sketching quadratic graphs and finding turning points.',
            [
              'Ask her to explain one homework question to you each week.',
              '10 minutes on the practice sheet before Monday’s class.',
            ],
            ['Quadratic graphs', 'Roots and turning points', 'Short quiz'],
          ),
          report(
            _english,
            'Her persuasive writing is lively and well organised.',
            'Reading comprehension: slowing down to find evidence.',
            ['15 minutes of reading together each evening.'],
            ['Persuasive letter', 'Comprehension practice'],
          ),
          report(
            _science,
            'Accurate diagrams and good use of key vocabulary.',
            'Balancing equations without a worked example.',
            ['Quiz her on the key words list.'],
            ['Respiration', 'Mini test'],
          ),
        ],
      };
    }
    return {
      'items': [
        report(
          _maths,
          'James is fluent with the quadratic formula and worked well under '
              'timed conditions.',
          'Multi-step problem questions on Paper 2.',
          ['Encourage one timed past-paper section each weekend.'],
          ['Paper 2 review', 'Vectors', 'Problem solving'],
        ),
        report(
          _chemistry,
          'An excellent practical write-up with a clear graph.',
          'Six-mark explanation questions.',
          ['Ask him to explain a reaction to you in his own words.'],
          ['Electrolysis', 'Exam technique'],
        ),
      ],
    };
  }

  // ── Feedback & chat ────────────────────────────────────────────────────

  List<_Json> _feedback(String? studentId) {
    _Json msg(int id, _Teacher? t, String body, int daysAgo, int h, int m) => {
      'id': id,
      'senderRole': t == null ? 2 : 1,
      'senderName': t?.name ?? _parentName,
      'body': body,
      'sentAt': _at(daysAgo, h, m),
    };
    _Json row(
      int id,
      _Kid kid,
      _Teacher teacher,
      String subject,
      String tone,
      List<_Json> messages, {
      int unread = 0,
      bool resolved = false,
    }) => {
      'feedbackId': id,
      'studentId': kid.id,
      'studentName': kid.name,
      'parentName': _parentName,
      'teacherName': teacher.name,
      'subject': subject,
      'tone': tone,
      'isPositive': tone == 'Positive',
      'isResolved': resolved,
      'unreadCount': unread,
      'teacherSentAt': messages.first['sentAt'],
      'messages': messages,
    };

    final all = [
      row(
        1,
        _emily,
        _hughes,
        'Great progress in algebra',
        'Positive',
        [
          msg(
            11,
            _hughes,
            'Emily had a brilliant session today. She solved every '
            'simultaneous equations question on her own and explained '
            'her method to the group. Her confidence has really grown '
            'this term.',
            2,
            17,
            10,
          ),
          msg(
            12,
            null,
            'That’s wonderful to hear, thank you! She’s been practising at '
            'home most evenings.',
            2,
            19,
            4,
          ),
          msg(
            13,
            _hughes,
            'It really shows. Next week we move on to quadratic graphs, so '
            '10 minutes on the practice sheet before Monday would be '
            'perfect.',
            1,
            8,
            40,
          ),
        ],
        unread: 1,
      ),
      row(
        2,
        _emily,
        _sharma,
        'Reading at home',
        'Note',
        [
          msg(
            21,
            _sharma,
            'Emily’s written work is strong, but she rushed the reading '
            'comprehension today. 15 minutes of reading each evening '
            'would really help her pace.',
            6,
            17,
            45,
          ),
          msg(
            22,
            null,
            'Thanks for letting us know. We’ll start a reading routine this '
            'week.',
            6,
            20,
            15,
          ),
        ],
        resolved: true,
      ),
      row(
        3,
        _james,
        _bennett,
        'Excellent practical write-up',
        'Positive',
        [
          msg(
            31,
            _bennett,
            'James produced one of the best rates of reaction write-ups in '
            'the group: a clear method and a beautifully drawn graph.',
            3,
            18,
            5,
          ),
        ],
        unread: 1,
      ),
      row(
        4,
        _james,
        _walker,
        'Mock exam revision',
        'Note',
        [
          msg(
            41,
            _walker,
            'Mocks start in three weeks. James knows the content; practising '
            'six-mark answers is now the priority.',
            8,
            18,
            30,
          ),
          msg(
            42,
            null,
            'Thank you, Mr Walker. Is there a booklet he can use at home?',
            8,
            19,
            50,
          ),
          msg(
            43,
            _walker,
            'Yes, I’ll hand him one on Saturday.',
            7,
            9,
            5,
          ),
        ],
      ),
    ];
    return studentId == null
        ? all
        : all.where((r) => '${r['studentId']}' == studentId).toList();
  }

  static const _peers = {
    1: (_hughes, _emily),
    2: (_sharma, _emily),
    3: (_bennett, _james),
  };

  List<_Json> get _threads => [
    for (final (id, snippet, daysAgo, h, m, unread, read) in [
      (1, 'See you both on Saturday 👍', 1, 19, 12, 1, false),
      (2, 'Here is the reading list we talked about.', 2, 18, 30, 0, false),
      (3, 'The mock timetable is now on the noticeboard.', 4, 16, 5, 0, false),
    ])
      {
        'threadId': id,
        'peerUserId': _peers[id]!.$1.userId,
        'peerName': _peers[id]!.$1.name,
        'peerOnline': id == 1,
        'relationshipTag': _peers[id]!.$2.name,
        'studentId': _peers[id]!.$2.id,
        'lastMessageSnippet': snippet,
        'lastMessageAt': _at(daysAgo, h, m),
        'unreadCount': unread,
        'lastOutboundRead': read,
      },
  ];

  List<_Json> _directMessages(int threadId) {
    final peer = _peers[threadId]?.$1;
    if (peer == null) return const [];
    _Json m(int id, bool mine, String body, int daysAgo, int h, int min) => {
      'id': '$threadId-$id',
      'senderUserId': mine ? _parentUserId : peer.userId,
      'body': body,
      'sentAt': _at(daysAgo, h, min),
    };
    return switch (threadId) {
      1 => [
        m(
          1,
          true,
          'Hi Mr Hughes, Emily will be about 10 minutes late on Saturday. '
          'She has a swimming lesson until 9:45.',
          1,
          18,
          51,
        ),
        m(
          2,
          false,
          'No problem at all, thanks for letting me know. I’ll keep a copy '
          'of the warm-up questions for her.',
          1,
          19,
          3,
        ),
        m(3, true, 'Thank you, that’s really kind!', 1, 19, 6),
        m(4, false, 'See you both on Saturday 👍', 1, 19, 12),
      ],
      2 => [
        m(
          1,
          true,
          'Could you suggest a few books Emily might enjoy?',
          2,
          17,
          55,
        ),
        m(2, false, 'Here is the reading list we talked about.', 2, 18, 30),
      ],
      _ => [
        m(1, false, 'The mock timetable is now on the noticeboard.', 4, 16, 5),
      ],
    };
  }

  List<_Json> get _notifications => [
    {
      'id': 'n1',
      'title': 'New feedback from Daniel Hughes',
      'body': 'Great progress in algebra',
      'type': 'Feedback',
      'isRead': false,
      'createdAt': _at(1, 8, 40),
    },
    {
      'id': 'n2',
      'title': 'Homework due soon',
      'body': 'Quadratic graphs: practice sheet is due in 2 days',
      'type': 'Assignment',
      'isRead': false,
      'createdAt': _at(0, 7, 30),
    },
    {
      'id': 'n3',
      'title': 'Homework marked',
      'body': 'Photosynthesis worksheet: 18 / 20',
      'type': 'Assignment',
      'isRead': true,
      'createdAt': _at(3, 18, 10),
    },
  ];
}
