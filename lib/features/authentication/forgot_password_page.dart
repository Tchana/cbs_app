import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/widgets/auth_header.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_login_view.dart';
import 'package:center_for_biblical_studies/services/password_reset_service.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/app_sizes.dart';
import 'package:center_for_biblical_studies/utils/constants/constants.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Email, then the 6-digit code with a new password. Pops `true` when done.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = '', this.service});

  final String initialEmail;
  final PasswordResetService? service;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final PasswordResetService _service =
      widget.service ?? PasswordResetService();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _codeSent = false;
  bool _verified = false;
  bool _done = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    // Leaving halfway must not leave the person signed in by the code.
    if (_verified && !_done) _service.finish().ignore();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n =>
      AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));

  String _describe(Object error) {
    if (error is AuthException) {
      if (error.statusCode == '429') return _l10n.translate('reset_wait');
      if (error.code == 'same_password') {
        return _l10n.translate('reset_same_password');
      }
      if (error.code == 'otp_expired') {
        return _l10n.translate('reset_wrong_code');
      }
    }
    return _l10n.unknownError;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      await _service.sendCode(_email.text);
      if (mounted) setState(() => _codeSent = true);
    });
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      // After a refused password, only the password is sent again.
      if (!_verified) {
        await _service.verifyCode(_email.text, _code.text);
        _verified = true;
      }
      await _service.setPassword(_password.text);
      _done = true;
      await _service.finish();
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final form = _buildForm();
    final title = _l10n.translate('reset_title');
    if (Adaptive.isDesktop(context)) {
      return DesktopLoginView(title: title, form: form);
    }
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          AuthHeader(title: title),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: form,
          ),
        ],
      ),
    );
  }

  // The shared TextInputField ignores validators, so these are form fields.
  Widget _field({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    bool obscure = false,
    TextInputType? keyboardType,
  }) =>
      TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorMaxLines: 3,
        ),
      );

  Widget _buildForm() {
    final l10n = _l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.translate(_codeSent ? 'reset_code_sent' : 'reset_intro'),
            style: smallStyle18.copyWith(fontSize: 14),
          ),
          gapH20,
          if (!_codeSent)
            _field(
              controller: _email,
              label: l10n.email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  (v ?? '').contains('@') ? null : l10n.translate('invalid_email'),
            )
          else ...[
            TextFormField(
              key: const Key('reset-code'),
              controller: _code,
              enabled: !_verified,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(labelText: l10n.translate('reset_code')),
              validator: (v) =>
                  (v ?? '').length == 6 ? null : l10n.translate('reset_code_length'),
            ),
            gapH20,
            _field(
              controller: _password,
              label: l10n.translate('reset_new_password'),
              obscure: true,
              validator: (v) => AppConstants.passwordRegex.hasMatch(v ?? '')
                  ? null
                  : l10n.translate('reset_password_rule'),
            ),
            gapH20,
            _field(
              controller: _confirm,
              label: l10n.confirmPassword,
              obscure: true,
              validator: (v) =>
                  v == _password.text ? null : l10n.passwordNotMatched,
            ),
          ],
          if (_error != null) ...[
            gapH12,
            Text(
              _error!,
              style: smallStyle18.copyWith(
                color: CbsColors.errorColor,
                fontSize: 14,
              ),
            ),
          ],
          gapH20,
          SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: _busy ? null : (_codeSent ? _changePassword : _sendCode),
              style: FilledButton.styleFrom(
                backgroundColor: CbsColors.primaryBrown,
                foregroundColor: CbsColors.white,
              ),
              child: _busy
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: CbsColors.white,
                      ),
                    )
                  : Text(
                      l10n.translate(
                        _codeSent ? 'reset_change' : 'reset_send_code',
                      ),
                    ),
            ),
          ),
          gapH12,
          if (_codeSent && !_verified)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _codeSent = false;
                        _error = null;
                        _code.clear();
                      }),
              child: Text(l10n.translate('reset_new_code')),
            ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.translate('reset_back')),
          ),
        ],
      ),
    );
  }
}
