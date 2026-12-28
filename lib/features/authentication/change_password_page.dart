import 'package:center_for_biblical_studies/features/authentication/login_page.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_login_view.dart';
import 'package:center_for_biblical_studies/services/password_reset_service.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/app_sizes.dart';
import 'package:center_for_biblical_studies/utils/constants/constants.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:center_for_biblical_studies/widgets/auth_header.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shown instead of the app until the emailed password has been replaced.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.onDone, this.service});

  final VoidCallback onDone;
  final PasswordResetService? service;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final PasswordResetService _service =
      widget.service ?? PasswordResetService();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n =>
      AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.setPassword(_password.text);
      widget.onDone();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is AuthException && error.code == 'same_password'
            ? _l10n.translate('reset_same_password')
            : _l10n.unknownError;
      });
    }
  }

  Future<void> _signOut() async {
    await _service.finish();
    Get.offAll(() => const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    final form = _buildForm();
    final title = _l10n.translate('change_title');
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

  Widget _buildForm() {
    final l10n = _l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.translate('change_intro'),
            style: smallStyle18.copyWith(fontSize: 14),
          ),
          gapH20,
          TextFormField(
            key: const Key('new-password'),
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.translate('reset_new_password'),
              border: const OutlineInputBorder(),
              errorMaxLines: 3,
            ),
            validator: (v) => AppConstants.passwordRegex.hasMatch(v ?? '')
                ? null
                : l10n.translate('reset_password_rule'),
          ),
          gapH20,
          TextFormField(
            key: const Key('confirm-password'),
            controller: _confirm,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.confirmPassword,
              border: const OutlineInputBorder(),
            ),
            validator: (v) =>
                v == _password.text ? null : l10n.passwordNotMatched,
          ),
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
              onPressed: _busy ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: CbsColors.primaryBrown,
                foregroundColor: CbsColors.white,
              ),
              child: Text(l10n.translate('change_save')),
            ),
          ),
          gapH12,
          TextButton(
            onPressed: _busy ? null : _signOut,
            child: Text(l10n.translate('change_sign_out')),
          ),
        ],
      ),
    );
  }
}
