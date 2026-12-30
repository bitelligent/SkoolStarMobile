import 'dart:async';

import 'package:skoolzstar/core/bloc/safe_cubit.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_state.dart';

/// Email sign-in: request a 6-digit code, then exchange it for a session.
/// On success the router reacts to the new session, as with a password.
class CodeLoginCubit extends SafeCubit<CodeLoginState> {
  CodeLoginCubit(this._repo, {DateTime Function() now = DateTime.now})
    : _now = now,
      super(const CodeLoginState());

  /// The server rejects a second request sooner than this.
  static const resendCooldown = Duration(seconds: 30);

  final AuthRepository _repo;
  final DateTime Function() _now;

  Timer? _ticker;
  String? _sentTo;
  DateTime? _sentAt;

  /// Sends a code to [email] and opens the code step. If one was sent there
  /// moments ago it is still valid, so the step just reopens.
  Future<void> requestCode(String email) async {
    if (state.isBusy) return;
    final address = email.trim();
    if (address.toLowerCase() == _sentTo?.toLowerCase() && _secondsLeft > 0) {
      emit(state.copyWith(email: address, error: null));
      _startCountdown();
      return;
    }
    await _send(address);
  }

  Future<void> resend() async {
    final email = state.email;
    if (email == null || state.isBusy || _secondsLeft > 0) return;
    await _send(email);
  }

  Future<void> verify(String code) async {
    final email = state.email;
    if (email == null || state.isBusy) return;
    emit(state.copyWith(busy: CodeLoginBusy.verifying, error: null));
    try {
      await _repo.loginWithCode(email: email, code: code);
      emit(state.copyWith(busy: CodeLoginBusy.none));
    } on Object catch (e, st) {
      _fail(switch (e) {
        UnauthorizedException() => 'That code is incorrect or has expired.',
        ApiException(statusCode: 429) =>
          'Too many incorrect attempts. Please request a new code.',
        _ => _commonMessage(e, st),
      });
    }
  }

  /// Leaves the code step (back to email and password).
  void back() {
    if (state.isBusy) return;
    _ticker?.cancel();
    emit(state.copyWith(email: null, error: null));
  }

  Future<void> _send(String email) async {
    emit(state.copyWith(busy: CodeLoginBusy.requesting, error: null));
    try {
      await _repo.requestLoginCode(email);
      if (isClosed) return;
      _sentTo = email;
      _sentAt = _now();
      emit(
        state.copyWith(
          email: email,
          busy: CodeLoginBusy.none,
          codesSent: state.codesSent + 1,
        ),
      );
      _startCountdown();
    } on Object catch (e, st) {
      _fail(switch (e) {
        UnauthorizedException() =>
          'This account is locked. Please contact your school.',
        ApiException(statusCode: 429) =>
          'Too many code requests. Please wait a few minutes and try again.',
        ApiException(statusCode: 502) =>
          "We couldn't send the email. Please try again.",
        _ => _commonMessage(e, st),
      });
    }
  }

  void _fail(String message) =>
      emit(state.copyWith(busy: CodeLoginBusy.none, error: message));

  static String _commonMessage(Object e, StackTrace st) => switch (e) {
    ForbiddenException(code: 'EMAIL_NOT_VERIFIED') =>
      "This email address hasn't been verified yet. Please verify it first.",
    ForbiddenException(code: 'CLIENT_INACTIVE' || 'INSTITUTE_INACTIVE') =>
      "Your school's account is inactive. Please contact your school.",
    _ => errorMessage(e, st),
  };

  /// Measured from the clock, not from ticks: timers stop while the user is
  /// away in their mail app.
  int get _secondsLeft {
    final sentAt = _sentAt;
    if (sentAt == null) return 0;
    final left = resendCooldown - _now().difference(sentAt);
    return (left.inMilliseconds / 1000).ceil().clamp(
      0,
      resendCooldown.inSeconds,
    );
  }

  void _startCountdown() {
    _ticker?.cancel();
    emit(state.copyWith(resendIn: _secondsLeft));
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = _secondsLeft;
      if (left == 0) timer.cancel();
      emit(state.copyWith(resendIn: left));
    });
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
