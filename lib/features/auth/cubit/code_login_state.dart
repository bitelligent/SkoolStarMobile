import 'package:freezed_annotation/freezed_annotation.dart';

part 'code_login_state.freezed.dart';

enum CodeLoginBusy { none, requesting, verifying }

@freezed
abstract class CodeLoginState with _$CodeLoginState {
  const factory CodeLoginState({
    /// Address the code was sent to; `null` until the code step is open.
    String? email,
    @Default(CodeLoginBusy.none) CodeLoginBusy busy,

    /// Seconds until another code may be requested.
    @Default(0) int resendIn,

    /// Codes sent so far. A change means the typed code is out of date.
    @Default(0) int codesSent,

    /// Last failure; cleared when the next request starts.
    String? error,
  }) = _CodeLoginState;

  const CodeLoginState._();

  bool get isBusy => busy != CodeLoginBusy.none;
}
