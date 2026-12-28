import 'package:center_for_biblical_studies/router/app_router.dart';
import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:center_for_biblical_studies/supabase/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? go(String address, {bool signedIn = true, bool change = false}) =>
      redirectFor(
        Uri.parse(address),
        signedIn: signedIn,
        mustChangePassword: change,
      );

  group('who may see an address', () {
    test('a visitor signs in first, then reaches the page asked for', () {
      final target = go('/courses/c1/assignments', signedIn: false)!;
      final next = Uri.parse(target).queryParameters['next'];
      expect(Uri.parse(target).path, Routes.login);
      expect(go(target), '/courses/c1/assignments');
      expect(next, '/courses/c1/assignments');
    });

    test('a visitor may open the sign-in pages only', () {
      expect(go('/', signedIn: false), Routes.login);
      expect(go(Routes.login, signedIn: false), isNull);
      expect(go(Routes.forgotPassword, signedIn: false), isNull);
      expect(go(Routes.welcome, signedIn: false), isNull);
    });

    test('a first password is replaced before anything else', () {
      expect(go('/courses', change: true), Routes.changePassword);
      expect(go(Routes.changePassword, change: true), isNull);
      expect(go(Routes.changePassword), Routes.home);
    });

    test('after signing in, only a page of this app is opened', () {
      expect(Routes.afterSignIn('//evil.example'), Routes.home);
      expect(Routes.afterSignIn('https://evil.example'), Routes.home);
      expect(Routes.afterSignIn('/login'), Routes.home);
      expect(Routes.afterSignIn('/library'), '/library');
    });
  });

  group('tabs and back', () {
    test('each page belongs to a tab', () {
      expect(Routes.tabOf('/'), 0);
      expect(Routes.tabOf('/teachers/t1'), 0);
      expect(Routes.tabOf('/library'), 1);
      expect(Routes.tabOf('/courses/c1/assignments/a1'), 2);
      expect(Routes.tabOf('/forum/r1'), 3);
      expect(Routes.tabOf('/settings'), 4);
    });

    test('back goes up one page', () {
      expect(Routes.parentOf('/courses/c1'), '/courses');
      expect(Routes.parentOf('/courses/c1/assignments'), '/courses/c1');
      expect(
        Routes.parentOf('/courses/c1/assignments/a1'),
        '/courses/c1/assignments',
      );
    });
  });

  group('file and video addresses', () {
    final base = SupabaseConfig.url;
    final stored = '$base/functions/v1/r2-files/lesson-files/l1/Le%C3%A7on%201.pdf';

    test('a stored file is found again from its address', () {
      final address = Routes.file(stored, title: 'Leçon 1', bookId: 'b1')!;
      expect(address, startsWith('/file/r2/lesson-files/l1/'));
      final uri = Uri.parse(address);
      expect(uri.queryParameters, {'title': 'Leçon 1', 'book': 'b1'});
      expect(Routes.storedUrl(uri), stored);

      final public = '$base/storage/v1/object/public/book-files/b.pdf';
      expect(Routes.storedUrl(Uri.parse(Routes.file(public)!)), public);
    });

    test("another site's file and signed links get no address", () {
      expect(Routes.file('https://evil.example/functions/v1/r2-files/a/b.pdf'), isNull);
      expect(Routes.file('$base/storage/v1/object/sign/book-files/b.pdf?token=x'), isNull);
      expect(Routes.file('https://example.org/book.pdf'), isNull);
      expect(Routes.file('file:///c:/secret'), isNull);
      expect(Routes.storedUrl(Uri.parse('/file/sign/book-files/b.pdf')), isNull);
    });

    test('videos play from known sites only', () {
      expect(Routes.video('https://youtu.be/abc'), startsWith('/video?link='));
      expect(Routes.isVideoSite('https://www.youtube.com/watch?v=a'), isTrue);
      expect(Routes.video('https://youtube.com.evil.example/x'), isNull);
      expect(Routes.video('javascript:alert(1)'), isNull);
    });
  });
}
