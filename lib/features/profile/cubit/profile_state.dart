import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:skoolzstar/core/utils/validators.dart';
import 'package:skoolzstar/data/models/user_model.dart';

part 'profile_state.freezed.dart';

@freezed
sealed class ProfileState with _$ProfileState {
  const factory ProfileState.initial() = ProfileInitial;
  const factory ProfileState.loading() = ProfileLoading;
  const factory ProfileState.loaded({
    required UserModel user,
    @Default(false) bool changePasswordEnabled,
    @Default(false) bool isSaving,
    @Default('') String firstNameDraft,
    @Default('') String lastNameDraft,
    @Default('') String currentPasswordDraft,
    @Default('') String newPasswordDraft,
    @Default('') String confirmPasswordDraft,

    /// Save was tapped: problems are shown at their fields from now on.
    @Default(false) bool submitted,

    /// What the server refused, until that field is changed.
    @Default(<ProfileField, String>{}) Map<ProfileField, String> serverErrors,

    /// A failure that belongs to no field (offline, …).
    String? errorMessage,
  }) = ProfileLoaded;
  const factory ProfileState.error(String message) = ProfileError;
}

enum ProfileField {
  firstName,
  lastName,
  currentPassword,
  newPassword,
  confirmPassword,
}

extension ProfileLoadedX on ProfileLoaded {
  /// Message under [field]: the server's answer, else (once Save was tapped)
  /// what is wrong with the current value.
  String? errorOf(ProfileField field) =>
      serverErrors[field] ?? (submitted ? _problemWith(field) : null);

  bool get isValid =>
      ProfileField.values.every((field) => _problemWith(field) == null);

  String? _problemWith(ProfileField field) {
    if (field == ProfileField.firstName) {
      return Validators.required(firstNameDraft, 'Enter your first name.');
    }
    if (field == ProfileField.lastName) {
      return Validators.required(lastNameDraft, 'Enter your last name.');
    }
    if (!changePasswordEnabled) return null;
    return switch (field) {
      ProfileField.currentPassword =>
        currentPasswordDraft.isEmpty ? 'Enter your current password.' : null,
      ProfileField.newPassword => Validators.newPassword(
        newPasswordDraft,
        current: currentPasswordDraft,
      ),
      _ => Validators.confirmPassword(
        confirmPasswordDraft,
        password: newPasswordDraft,
      ),
    };
  }
}
