import 'package:center_for_biblical_studies/shared/resolve_storage_view_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resolveStorageViewUrl returns non-storage URLs unchanged', () async {
    const external = 'https://example.com/file.pdf';
    expect(await resolveStorageViewUrl(external), external);
  });

  test('parseSupabaseStorageObjectLocation decodes the path once', () {
    final location = parseSupabaseStorageObjectLocation(Uri.parse(
      'https://x.supabase.co/storage/v1/object/public/book-files/files/a%20b%2520c.pdf',
    ));
    expect(location, ('book-files', 'files/a b%20c.pdf', 'public'));
  });

  test('parseSupabaseStorageObjectLocation recognises files kept in R2', () {
    final location = parseSupabaseStorageObjectLocation(Uri.parse(
      'https://x.supabase.co/functions/v1/r2-files/lesson-files/course/a.mp3',
    ));
    expect(location, ('lesson-files', 'course/a.mp3', 'r2'));
  });
}
