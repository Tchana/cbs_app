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
}
