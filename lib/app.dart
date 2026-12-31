import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:skoolzstar/core/config/app_config.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/token_store.dart';
import 'package:skoolzstar/core/push/push_notification_service.dart';
import 'package:skoolzstar/core/router/app_router.dart';
import 'package:skoolzstar/core/speech/dictation_engine.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/storage/key_value_store.dart';
import 'package:skoolzstar/core/theme/app_theme.dart';
import 'package:skoolzstar/core/utils/attachment_picker.dart';
import 'package:skoolzstar/core/utils/stream_merge.dart';
import 'package:skoolzstar/core/widgets/keyboard_dismisser.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/models/branding.dart';
import 'package:skoolzstar/data/realtime/chat_realtime.dart';
import 'package:skoolzstar/data/repositories/api_chat_repository.dart';
import 'package:skoolzstar/data/repositories/attendance_repository.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/branding_repository.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/data/repositories/class_repository.dart';
import 'package:skoolzstar/data/repositories/device_token_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_subjects_repository.dart';
import 'package:skoolzstar/data/repositories/homework_repository.dart';
import 'package:skoolzstar/data/repositories/institute_repository.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';
import 'package:skoolzstar/data/repositories/notifications_repository.dart';
import 'package:skoolzstar/data/repositories/parent/assignment_submission_repository.dart';
import 'package:skoolzstar/data/repositories/parent/child_assignments_repository.dart';
import 'package:skoolzstar/data/repositories/parent/child_attendance_repository.dart';
import 'package:skoolzstar/data/repositories/parent/child_progress_repository.dart';
import 'package:skoolzstar/data/repositories/parent/child_schedule_repository.dart';
import 'package:skoolzstar/data/repositories/parent/child_subjects_repository.dart';
import 'package:skoolzstar/data/repositories/parent/children_repository.dart';
import 'package:skoolzstar/data/repositories/parent/guardian_repository.dart';
import 'package:skoolzstar/data/repositories/parent/leave_repository.dart';
import 'package:skoolzstar/data/repositories/parent/progress_report_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/data/repositories/subject_repository.dart';
import 'package:skoolzstar/data/repositories/teacher_catalog.dart';
import 'package:skoolzstar/data/repositories/user_repository.dart';
import 'package:skoolzstar/features/branding/cubit/brand_cubit.dart';
import 'package:skoolzstar/features/notifications/cubit/notifications_cubit.dart';
import 'package:skoolzstar/features/notifications/push_navigator.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';
import 'package:skoolzstar/features/parent/common/children_cubit.dart';

class SkoolzStarApp extends StatefulWidget {
  const SkoolzStarApp({
    required this.tokenStore,
    this.keyValueStore,
    this.initialBranding,
    this.httpClient,
    this.push,
    super.key,
  });

  /// Already loaded with any persisted session (see `main`).
  final TokenStore tokenStore;

  /// Small-preferences store (defaults to the secure store).
  final KeyValueStore? keyValueStore;

  /// Branding cached by the previous run (see `main`).
  final Branding? initialBranding;

  /// Overrides the HTTP client (tests).
  final http.Client? httpClient;

  /// Firebase push notifications (see `main`); none in tests.
  final PushNotificationService? push;

  @override
  State<SkoolzStarApp> createState() => _SkoolzStarAppState();
}

class _SkoolzStarAppState extends State<SkoolzStarApp>
    with WidgetsBindingObserver {
  late final ApiClient _apiClient = ApiClient(
    httpClient: widget.httpClient,
    accessToken: () => widget.tokenStore.accessToken,
    // A 401 on an authenticated call means the session is no longer valid
    // (the backend's refresh endpoint can't renew it), so sign out and let the
    // router send the user to login.
    // Several requests are usually in flight when the token dies; sign out
    // once, not once per response.
    onUnauthorized: () async {
      if (_authRepository.isSignedIn) await _authRepository.logout();
      return false;
    },
  );
  late final PushNotificationService _push =
      widget.push ?? PushNotificationService.disabled();
  late final AuthRepository _authRepository = AuthRepositoryImpl(
    apiClient: _apiClient,
    tokenStore: widget.tokenStore,
    // Unregister this device while the bearer token is still valid.
    beforeLogout: _push.onSigningOut,
  );
  late final TeacherCatalogSource _catalog = TeacherCatalogSource(
    apiClient: _apiClient,
    authRepository: _authRepository,
  );

  // Shared with push navigation, which runs above the widget tree.
  late final SessionRepository _sessionRepository = SessionRepositoryImpl(
    apiClient: _apiClient,
    authRepository: _authRepository,
  );

  // Parent module data.
  late final ChildrenRepository _childrenRepository = ChildrenRepositoryImpl(
    apiClient: _apiClient,
    authRepository: _authRepository,
  );

  // Chat: REST + SignalR. One realtime link shared by both perspectives.
  late final ChatRealtime _realtime = ChatRealtime.forServer(
    baseUrl: AppConfig.apiBaseUrl,
    accessToken: () => widget.tokenStore.accessToken,
  );
  late final ApiChatRepository _teacherChatRepository = ApiChatRepository(
    apiClient: _apiClient,
    realtime: _realtime,
    asParent: false,
  );
  late final ApiChatRepository _parentChatRepository = ApiChatRepository(
    apiClient: _apiClient,
    realtime: _realtime,
    asParent: true,
    ownStudentId: () {
      final session = _authRepository.session.value;
      return session.role == AppRole.student
          ? session.context?.studentId
          : null;
    },
  );
  late final KeyValueStore _keyValueStore =
      widget.keyValueStore ?? SecureKeyValueStore();

  // White-label branding: refreshed on every login / institute switch.
  late final BrandCubit _brandCubit = BrandCubit(
    repository: BrandingRepositoryImpl(
      apiClient: _apiClient,
      store: _keyValueStore,
    ),
    auth: _authRepository,
    initial: widget.initialBranding,
  );

  // Voice dictation is only offered where the OS has a recogniser.
  late final DictationEngine? _dictation =
      defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS
      ? SpeechToTextEngine()
      : null;

  // In-app notifications (bell badge + list), fed by the API and nudged by
  // chat events so a new message shows on the badge quickly.
  late final NotificationsRepository _notificationsRepository =
      NotificationsRepositoryImpl(_apiClient);
  late final NotificationsCubit _notificationsCubit = NotificationsCubit(
    repository: _notificationsRepository,
    auth: _authRepository,
    events: mergeStreams([
      _teacherChatRepository.events,
      _parentChatRepository.events,
    ]),
  );
  late final GoRouter _router = buildRouter(
    session: _authRepository.session,
    parentChatRepository: _parentChatRepository,
  );

  late final PushNavigator _pushNavigator = PushNavigator(
    taps: _push.taps,
    router: _router,
    session: _authRepository.session,
    teacherChat: _teacherChatRepository,
    parentChat: _parentChatRepository,
    notifications: _notificationsCubit,
    schools: _schools,
    sessions: _sessionRepository,
  );

  // Parent's selected child; above the router (see build).
  late final ChildrenCubit _childrenCubit = ChildrenCubit(
    repository: _childrenRepository,
    store: _keyValueStore,
    auth: _authRepository,
  );

  /// Switches a parent to the school of a tapped notification's item.
  late final SchoolContextResolver _schools = SchoolContextResolver(
    api: _apiClient,
    auth: _authRepository,
    children: _childrenCubit,
  );
  StreamSubscription<Object?>? _pushReceived;
  bool _wasSignedIn = false;

  String? _realtimeKey;
  Future<void> _realtimeChain = Future.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authRepository.session.addListener(_syncRealtime);
    _syncRealtime();
    _initPush();
  }

  void _initPush() {
    if (!_push.enabled) return;
    _push.attach(
      tokens: DeviceTokenRepositoryImpl(_apiClient),
      isSignedIn: () => _authRepository.isSignedIn,
    );
    // Start listening for taps (each is queued until the app is ready).
    _pushNavigator.start();
    // A push in the foreground: the badge and an open list catch up.
    _pushReceived = _push.received.listen(
      (_) => unawaited(_notificationsCubit.refreshCount()),
    );
    _authRepository.signedIn.addListener(_syncPushToken);
    _syncPushToken(); // restored session: register on every start
  }

  /// Registers the device token after each login (password or email code)
  /// and on start with a saved session. Tokens belong to the user account,
  /// so a role switch needs nothing.
  void _syncPushToken() {
    final signedIn = _authRepository.isSignedIn;
    if (signedIn && !_wasSignedIn) unawaited(_push.onSignedIn());
    _wasSignedIn = signedIn;
  }

  /// Keeps the chat link tied to the active role: connect when a teacher /
  /// parent role is active, reconnect (new token) when it changes, close on
  /// sign-out.
  void _syncRealtime() {
    final session = _authRepository.session.value;
    final key = session.role != null ? session.contextKey : null;
    if (key == _realtimeKey) return;
    _realtimeKey = key;
    _teacherChatRepository.clearCache();
    _parentChatRepository.clearCache();
    _realtimeChain = _realtimeChain.then((_) async {
      await _realtime.stop();
      if (mounted && _realtimeKey == key && key != null) _realtime.start();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _realtimeKey != null) {
      _realtime.onAppResumed();
      _notificationsCubit.onResumed();
    }
    if (state == AppLifecycleState.resumed && _authRepository.isSignedIn) {
      // Retries a registration that failed (offline) earlier.
      unawaited(_push.syncToken());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authRepository.session.removeListener(_syncRealtime);
    if (_push.enabled) {
      _authRepository.signedIn.removeListener(_syncPushToken);
      unawaited(_pushReceived?.cancel());
      unawaited(_pushNavigator.dispose());
    }
    _teacherChatRepository.dispose();
    _parentChatRepository.dispose();
    unawaited(_realtime.dispose());
    unawaited(_notificationsCubit.close());
    unawaited(_childrenCubit.close());
    unawaited(_brandCubit.close());
    _apiClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: _authRepository),
        RepositoryProvider<SchoolContextResolver>.value(value: _schools),
        RepositoryProvider<InstituteRepository>(
          create: (_) => InstituteRepositoryImpl(_authRepository),
        ),
        RepositoryProvider<UserRepository>(
          create: (_) => UserRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<SessionRepository>.value(
          value: _sessionRepository,
        ),
        RepositoryProvider<ClassRepository>(
          create: (_) => ClassRepositoryImpl(_catalog),
        ),
        RepositoryProvider<SubjectRepository>(
          create: (_) => SubjectRepositoryImpl(_catalog),
        ),
        RepositoryProvider<AttendanceRepository>(
          create: (_) => AttendanceRepositoryImpl(_apiClient),
        ),
        RepositoryProvider<HomeworkRepository>(
          create: (_) => HomeworkRepositoryImpl(_apiClient),
        ),
        RepositoryProvider<FeedbackRepository>(
          create: (_) => FeedbackRepositoryImpl(_apiClient),
        ),
        RepositoryProvider<MissingFeedbackRepository>(
          create: (_) => MissingFeedbackRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<FeedbackSubjectsRepository>(
          create: (_) => FeedbackSubjectsRepositoryImpl(_apiClient),
        ),
        RepositoryProvider<FeedbackGuidelinesRepository>(
          create: (_) => FeedbackGuidelinesRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        // Parent routes override this with the parent-perspective instance
        // (see `buildRouter`).
        RepositoryProvider<ChatRepository>.value(
          value: _teacherChatRepository,
        ),
        RepositoryProvider<NotificationsRepository>.value(
          value: _notificationsRepository,
        ),
        // ── Parent module ──
        RepositoryProvider<ChildrenRepository>.value(
          value: _childrenRepository,
        ),
        RepositoryProvider<ChildScheduleRepository>(
          create: (_) => ChildScheduleRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<ChildAttendanceRepository>(
          create: (_) => ChildAttendanceRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<ChildAssignmentsRepository>(
          create: (_) => ChildAssignmentsRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<ChildSubjectsRepository>(
          create: (_) => ChildSubjectsRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<ProgressReportRepository>(
          create: (_) => ProgressReportRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<AttachmentPicker>(
          create: (_) => DeviceAttachmentPicker(),
        ),
        RepositoryProvider<AssignmentSubmissionRepository>(
          create: (ctx) => AssignmentSubmissionRepositoryImpl(
            apiClient: _apiClient,
            assignments: ctx.read<ChildAssignmentsRepository>(),
          ),
        ),
        RepositoryProvider<ChildProgressRepository>(
          create: (_) => ChildProgressRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
        RepositoryProvider<LeaveRepository>(
          create: (_) => LeaveRepositoryImpl(_apiClient),
        ),
        RepositoryProvider<GuardianRepository>(
          create: (_) => GuardianRepositoryImpl(
            apiClient: _apiClient,
            authRepository: _authRepository,
          ),
        ),
      ],
      // Above the router so the parent shell, its tabs and pushed screens
      // all share one "selected child".
      child: MultiBlocProvider(
        providers: [
          BlocProvider<BrandCubit>.value(value: _brandCubit),
          BlocProvider<NotificationsCubit>.value(value: _notificationsCubit),
          BlocProvider<ChildrenCubit>.value(value: _childrenCubit),
        ],
        child: BlocBuilder<BrandCubit, BrandState>(
          buildWhen: (a, b) => a.colors != b.colors || a.appName != b.appName,
          builder: (context, brand) => MaterialApp.router(
            title: brand.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(brand.colors),
            routerConfig: _router,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: mq.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.1,
                  ),
                ),
                child: KeyboardDismisser(
                  child: DictationScope(engine: _dictation, child: child!),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
