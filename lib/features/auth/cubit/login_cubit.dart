import 'package:skoolzstar/core/bloc/safe_cubit.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/features/auth/cubit/login_state.dart';

class LoginCubit extends SafeCubit<LoginState> {
  LoginCubit(this._repo) : super(const LoginState.initial());

  final AuthRepository _repo;

  Future<void> submit({
    required String email,
    required String password,
    String? contextKey,
  }) async {
    if (state is LoginLoading) return;
    emit(const LoginState.loading());
    try {
      await _repo.login(
        email: email,
        password: password,
        contextKey: contextKey,
      );
      emit(const LoginState.success());
    } on UnauthorizedException {
      emit(const LoginState.failure('Incorrect email or password.'));
    } on ApiException catch (e) {
      emit(LoginState.failure(e.message));
    } on Object catch (e, st) {
      emit(LoginState.failure(errorMessage(e, st)));
    }
  }
}
