/// Where app updates come from: the GitHub releases of this repository.
/// CI publishes the installers and version.json there on each release tag.
class ReleaseSource {
  ReleaseSource._();

  static const String repository = 'Tchana/cbs_app';

  static const String _latest =
      'https://github.com/$repository/releases/latest/download';

  static const String updateManifestUrl = '$_latest/version.json';

  static String assetUrl(String assetFileName) => '$_latest/$assetFileName';
}
