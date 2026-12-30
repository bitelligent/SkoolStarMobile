import 'package:skoolzstar/core/bloc/safe_cubit.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/data/repositories/user_repository.dart';
import 'package:skoolzstar/features/profile/cubit/profile_state.dart';

class ProfileCubit extends SafeCubit<ProfileState> {
  ProfileCubit(this._repo) : super(const ProfileState.initial());

  final UserRepository _repo;

  Future<void> load() async {
    emit(const ProfileState.loading());
    try {
      final user = await _repo.getCurrentUser();
      emit(
        ProfileState.loaded(
          user: user,
          firstNameDraft: user.firstName,
          lastNameDraft: user.lastName,
        ),
      );
    } on Object catch (e, st) {
      emit(ProfileState.error(errorMessage(e, st)));
    }
  }

  void setFirstName(String v) => _edit(
    ProfileField.firstName,
    (s) => s.copyWith(firstNameDraft: v),
  );

  void setLastName(String v) => _edit(
    ProfileField.lastName,
    (s) => s.copyWith(lastNameDraft: v),
  );

  void setCurrentPassword(String v) => _edit(
    ProfileField.currentPassword,
    (s) => s.copyWith(currentPasswordDraft: v),
  );

  void setNewPassword(String v) => _edit(
    ProfileField.newPassword,
    (s) => s.copyWith(newPasswordDraft: v),
  );

  void setConfirmPassword(String v) => _edit(
    ProfileField.confirmPassword,
    (s) => s.copyWith(confirmPasswordDraft: v),
  );

  /// Applies a typed value; what the server said about the old one is dropped.
  void _edit(ProfileField field, ProfileLoaded Function(ProfileLoaded) change) {
    final s = state;
    if (s is! ProfileLoaded) return;
    emit(
      change(s).copyWith(
        serverErrors: {...s.serverErrors}..remove(field),
        errorMessage: null,
      ),
    );
  }

  void toggleChangePassword(bool v) {
    final s = state;
    if (s is ProfileLoaded) emit(_withoutPasswords(s, enabled: v));
  }

  ProfileLoaded _withoutPasswords(ProfileLoaded s, {bool enabled = false}) =>
      s.copyWith(
        changePasswordEnabled: enabled,
        currentPasswordDraft: '',
        newPasswordDraft: '',
        confirmPasswordDraft: '',
        submitted: false,
        serverErrors: const {},
        errorMessage: null,
      );

  Future<bool> save() async {
    final s = state;
    if (s is! ProfileLoaded || s.isSaving) return false;
    if (!s.isValid) {
      emit(s.copyWith(submitted: true, errorMessage: null));
      return false;
    }

    emit(
      s.copyWith(
        isSaving: true,
        submitted: true,
        serverErrors: const {},
        errorMessage: null,
      ),
    );
    try {
      final updated = await _repo.updateProfile(
        firstName: s.firstNameDraft.trim(),
        lastName: s.lastNameDraft.trim(),
        currentPassword: s.changePasswordEnabled
            ? s.currentPasswordDraft
            : null,
        newPassword: s.changePasswordEnabled ? s.newPasswordDraft : null,
      );
      emit(_withoutPasswords(s.copyWith(user: updated, isSaving: false)));
      return true;
    } on Object catch (e, st) {
      final fields = _fieldErrors(e, changingPassword: s.changePasswordEnabled);
      emit(
        s.copyWith(
          isSaving: false,
          submitted: true,
          serverErrors: fields,
          errorMessage: fields.isEmpty ? errorMessage(e, st) : null,
        ),
      );
      return false;
    }
  }

  /// Sorts a refusal by field. The server names either the property
  /// (`NewPassword`) or the broken rule (`PasswordMismatch` = wrong current
  /// password, `PasswordTooShort`, `PasswordRequiresDigit`, …).
  static Map<ProfileField, String> _fieldErrors(
    Object error, {
    required bool changingPassword,
  }) {
    if (error is! ValidationException) return const {};
    final found = <ProfileField, List<String>>{};
    void add(ProfileField field, Iterable<String> messages) =>
        found.putIfAbsent(field, () => []).addAll(messages);

    bool wrongCurrent(String message) {
      final m = message.toLowerCase();
      return m.contains('password') &&
          (m.contains('incorrect') || m.contains('current'));
    }

    for (final MapEntry(:key, :value) in error.fieldErrors.entries) {
      final name = key.split('.').last.toLowerCase();
      if (name == 'firstname') {
        add(ProfileField.firstName, value);
      } else if (name == 'lastname') {
        add(ProfileField.lastName, value);
      } else if (!changingPassword) {
        continue;
      } else if (name == 'passwordmismatch' || name == 'currentpassword') {
        add(ProfileField.currentPassword, value.map(_currentPasswordText));
      } else if (name.startsWith('confirm')) {
        add(ProfileField.confirmPassword, value);
      } else if (name.startsWith('password') || name == 'newpassword') {
        add(ProfileField.newPassword, value);
      }
    }
    if (found.isEmpty && changingPassword && wrongCurrent(error.message)) {
      add(ProfileField.currentPassword, [_currentPasswordText(error.message)]);
    }
    return found.map((field, texts) => MapEntry(field, texts.join('\n')));
  }

  static String _currentPasswordText(String message) =>
      message.toLowerCase().contains('incorrect')
      ? 'Your current password is incorrect.'
      : message;
}
