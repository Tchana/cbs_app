import 'package:center_for_biblical_studies/features/authentication/forgot_password_page.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/password_reset_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeReset extends PasswordResetService {
  final calls = <String>[];
  AuthException? refusePassword;

  @override
  Future<void> sendCode(String email) async => calls.add('send $email');

  @override
  Future<void> verifyCode(String email, String code) async =>
      calls.add('verify $email $code');

  @override
  Future<void> setPassword(String password) async {
    final refusal = refusePassword;
    refusePassword = null;
    if (refusal != null) throw refusal;
    calls.add('set $password');
  }

  @override
  Future<void> finish() async => calls.add('finish');
}

Future<void> open(WidgetTester tester, FakeReset service, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('fr')],
      home: ForgotPasswordPage(initialEmail: 'awa@ecole.org', service: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String label) async {
  final button = find.text(label).last;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String code, String password) async {
  final fields = find.byType(EditableText);
  await tester.enterText(fields.at(0), code);
  await tester.enterText(fields.at(1), password);
  await tester.enterText(fields.at(2), password);
}

void main() {
  for (final size in const [Size(390, 844), Size(1400, 900)]) {
    testWidgets('code, then new password, then signed out ($size)',
        (tester) async {
      final service = FakeReset();
      await open(tester, service, size);

      await press(tester, 'Send code');
      // More than 6 digits and letters are dropped by the field.
      await fill(tester, '12a3456789', 'Nouveau1!');
      await press(tester, 'Change password');

      expect(service.calls, [
        'send awa@ecole.org',
        'verify awa@ecole.org 123456',
        'set Nouveau1!',
        'finish',
      ]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a weak password or short code is not sent', (tester) async {
    final service = FakeReset();
    await open(tester, service, const Size(390, 844));
    await press(tester, 'Send code');
    await fill(tester, '123', 'simple');
    await press(tester, 'Change password');

    expect(service.calls, ['send awa@ecole.org']);
    expect(find.text('Enter the 6 digits'), findsOneWidget);
    expect(find.textContaining('At least 8 characters'), findsOneWidget);
  });

  testWidgets('a refused password does not use the code twice', (tester) async {
    final service = FakeReset()
      ..refusePassword = const AuthException('same', code: 'same_password');
    await open(tester, service, const Size(390, 844));
    await press(tester, 'Send code');
    await fill(tester, '123456', 'Ancien1!x');
    await press(tester, 'Change password');
    expect(find.textContaining('different from the old one'), findsOneWidget);

    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(1), 'Nouveau1!');
    await tester.enterText(fields.at(2), 'Nouveau1!');
    await press(tester, 'Change password');

    expect(
      service.calls.where((c) => c.startsWith('verify')),
      hasLength(1),
    );
    expect(service.calls, containsAllInOrder(['set Nouveau1!', 'finish']));
  });
}
