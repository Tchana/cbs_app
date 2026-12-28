import 'package:center_for_biblical_studies/models/app_update_info.dart';
import 'package:center_for_biblical_studies/services/release_source.dart';
import 'package:center_for_biblical_studies/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

AppUpdateInfo _info(String asset) => AppUpdateInfo.fromJson({
      'version': '2.0.0',
      'assets': {'android': asset},
    }, 'android');

void main() {
  test('updates are read from the latest GitHub release', () {
    expect(ReleaseSource.updateManifestUrl,
        'https://github.com/Tchana/cbs_app/releases/latest/download/version.json');
  });

  test('a full download address is used as it is', () {
    const url =
        'https://github.com/Tchana/cbs_app/releases/download/v2.0.0/cbs_app-2.0.0-android.apk';
    expect(_info(url).resolvedDownloadUrl, url);
  });

  test('a bare file name is looked up in the latest release', () {
    expect(_info('cbs.apk').resolvedDownloadUrl,
        'https://github.com/Tchana/cbs_app/releases/latest/download/cbs.apk');
  });
}
