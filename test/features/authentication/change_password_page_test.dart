import 'package:center_for_biblical_studies/features/authentication/change_password_page.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/password_reset_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeService extends PasswordResetService {
  String? saved;

  @override
  Future<void> setPassword(String password) async => saved = password;
}

void main() {
  test('each language has its own wording', () {
    String title(String code) =>
        AppLocalizations(Locale(code)).translate('change_title');
    expect(title('fr'), 'Choisissez votre mot de passe');
    expect(title('en'), 'Choose your password');
  });

  testWidgets('the app opens only after a strong, confirmed password is saved', (
    tester,
  ) async {
    final service = _FakeService();
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ChangePasswordPage(service: service, onDone: () => done = true),
      ),
    );

    Future<void> submit(String password, String confirm) async {
      await tester.enterText(find.byKey(const Key('new-password')), password);
      await tester.enterText(find.byKey(const Key('confirm-password')), confirm);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    await submit('short', 'short');
    await submit('Strong#2026', 'Strong#2027');
    expect(service.saved, isNull);
    expect(done, isFalse);

    await submit('Strong#2026', 'Strong#2026');
    expect(service.saved, 'Strong#2026');
    expect(done, isTrue);
  });
}
