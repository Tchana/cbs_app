import 'package:supabase_flutter/supabase_flutter.dart';

/// Forgotten password: a 6-digit code goes to the person's email, then they
/// choose a new password.
class PasswordResetService {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Supabase answers the same whether or not the address has an account.
  Future<void> sendCode(String email) =>
      _auth.resetPasswordForEmail(email.trim());

  /// Opens a temporary session, which [finish] closes again. A code works once.
  Future<void> verifyCode(String email, String code) async {
    await _auth.verifyOTP(
      type: OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    );
  }

  /// Also ends the "change it at first sign-in" requirement of a new account.
  Future<void> setPassword(String password) async {
    await _auth.updateUser(
      UserAttributes(
        password: password,
        data: {'must_change_password': false},
      ),
    );
  }

  /// True while the person still uses the password that was emailed to them.
  bool get mustChangePassword {
    try {
      return _auth.currentUser?.userMetadata?['must_change_password'] == true;
    } catch (_) {
      return false; // No server in widget tests.
    }
  }

  /// The person signs in again with the new password.
  Future<void> finish() => _auth.signOut();
}
