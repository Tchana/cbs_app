import 'package:center_for_biblical_studies/shared/resolve_storage_view_url.dart';
import 'package:center_for_biblical_studies/supabase/supabase_config.dart';

/// Every address of the app, and how to read one back.
class Routes {
  Routes._();

  static const home = '/';
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const forgotPassword = '/login/forgot-password';
  static const changePassword = '/change-password';
  static const library = '/library';
  static const courses = '/courses';
  static const forum = '/forum';
  static const settings = '/settings';
  static const announcements = '/announcements';
  static const teachers = '/teachers';

  /// The tabs, in the order of the menu.
  static const tabs = [home, library, courses, forum, settings];

  static String teacher(String id) => '$teachers/${_part(id)}';
  static String book(String id) => '/books/${_part(id)}';
  static String course(String id) => '$courses/${_part(id)}';
  static String assignments(String courseId) =>
      '${course(courseId)}/assignments';
  static String assignment(String courseId, String id) =>
      '${assignments(courseId)}/${_part(id)}';
  static String chat(String roomId) => '$forum/${_part(roomId)}';

  static String _part(String value) => Uri.encodeComponent(value);

  /// The tab an address belongs to.
  static int tabOf(String path) {
    for (var i = 1; i < tabs.length; i++) {
      if (path == tabs[i] || path.startsWith('${tabs[i]}/')) return i;
    }
    return 0;
  }

  static bool isTab(String path) => tabs.contains(path);

  /// Where the back button of a page inside a tab leads.
  static String parentOf(String path) {
    final segments = Uri.parse(path).pathSegments;
    if (segments.length < 2) return home;
    return '/${segments.sublist(0, segments.length - 1).map(_part).join('/')}';
  }

  /// Where to go after signing in: only ever a page of this app.
  static String afterSignIn(String? next) {
    if (next == null || !next.startsWith('/') || next.startsWith('//')) {
      return home;
    }
    final path = Uri.tryParse(next)?.path ?? home;
    if (path == splash || path == welcome || path.startsWith(login)) {
      return home;
    }
    return next;
  }

  // ---------------------------------------------------------------------------
  // Files and videos. An address holds where a file is stored, never a signed
  // link and never another site's file. The server still decides who may read.
  // ---------------------------------------------------------------------------

  static const _storedKinds = {'r2', 'public', 'authenticated'};
  static const _videoSites = [
    'youtube.com',
    'youtube-nocookie.com',
    'youtu.be',
    'vimeo.com',
  ];

  /// The page reading one of the school's files, or null for any other link.
  static String? file(String url, {String? title, String? bookId}) =>
      _stored('file', url, {'title': title, 'book': bookId});

  /// The page playing a video, or null when the link gets no address.
  static String? video(String url, {String? title}) {
    final stored = _stored('video', url, {'title': title});
    if (stored != null) return stored;
    if (!isVideoSite(url)) return null;
    return Uri(
      path: '/video',
      queryParameters: _query({'link': url.trim(), 'title': title}),
    ).toString();
  }

  static bool isVideoSite(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    return _videoSites.any((site) => host == site || host.endsWith('.$site'));
  }

  /// The storage link behind a `/file/…` or `/video/…` address.
  static String? storedUrl(Uri address) {
    final segments = address.pathSegments;
    if (segments.length < 4) return null;
    final kind = segments[1];
    final rest = segments.sublist(2);
    if (!_storedKinds.contains(kind) || rest.any(_isUnsafe)) return null;
    return Uri.parse(SupabaseConfig.url).replace(
      pathSegments: [
        if (kind == 'r2') ...['functions', 'v1', 'r2-files'],
        if (kind != 'r2') ...['storage', 'v1', 'object', kind],
        ...rest,
      ],
    ).toString();
  }

  static bool _isUnsafe(String segment) =>
      segment.isEmpty || segment == '.' || segment == '..';

  static String? _stored(
    String page,
    String url,
    Map<String, String?> query,
  ) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    if (uri.origin != Uri.parse(SupabaseConfig.url).origin) return null;
    final location = parseSupabaseStorageObjectLocation(uri);
    if (location == null) return null;
    final (bucket, path, kind) = location;
    final segments = path.split('/');
    if (!_storedKinds.contains(kind) || segments.any(_isUnsafe)) return null;
    final address = Uri(
      pathSegments: [page, kind, bucket, ...segments],
      queryParameters: _query(query),
    );
    return '/$address';
  }

  static Map<String, String>? _query(Map<String, String?> values) {
    final kept = {
      for (final entry in values.entries)
        if ((entry.value ?? '').trim().isNotEmpty)
          entry.key: entry.value!.trim(),
    };
    return kept.isEmpty ? null : kept;
  }
}
