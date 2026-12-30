/// Form checks shared by the app's screens. Each returns the message to show,
/// or `null` when the value is fine.
abstract final class Validators {
  /// Shortest password the app sends; the server may ask for more and its
  /// answer is then shown at the field.
  static const minPasswordLength = 6;

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(v)) return 'Enter a valid email, like you@school.com';
    return null;
  }

  static String? required(String value, String message) =>
      value.trim().isEmpty ? message : null;

  static String? newPassword(String value, {required String current}) {
    if (value.isEmpty) return 'Enter a new password.';
    if (value.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters.';
    }
    if (value == current) {
      return 'Choose a password different from your current one.';
    }
    return null;
  }

  static String? confirmPassword(String value, {required String password}) {
    if (value.isEmpty) return 'Enter the new password again.';
    if (value != password) return 'This does not match the new password.';
    return null;
  }
}
