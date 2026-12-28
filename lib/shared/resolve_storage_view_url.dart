import 'package:supabase_flutter/supabase_flutter.dart';

/// Parses Supabase storage object URLs and returns a short-lived signed URL
/// so WebView can load files (WebView requests do not send Supabase auth headers).
Future<String> resolveStorageViewUrl(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return trimmed;

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return trimmed;

  final parsed = parseSupabaseStorageObjectLocation(uri);
  if (parsed == null) return trimmed;

  final (bucket, objectPath, accessKind) = parsed;
  if (accessKind == 'sign') return trimmed;

  try {
    if (accessKind == 'r2') {
      final response = await Supabase.instance.client.functions.invoke(
        'r2-files',
        body: {'action': 'read', 'bucket': bucket, 'path': objectPath},
      );
      return (response.data as Map?)?['url'] as String? ?? trimmed;
    }
    return await Supabase.instance.client.storage
        .from(bucket)
        .createSignedUrl(objectPath, 3600);
  } catch (_) {
    return trimmed;
  }
}

/// A link that saves the file under [fileName] instead of showing it.
/// [signed] is the viewing link already obtained for [url].
Future<String> resolveStorageDownloadUrl(
  String url, {
  required String signed,
  required String fileName,
}) async {
  final uri = Uri.tryParse(url.trim());
  final parsed =
      uri == null ? null : parseSupabaseStorageObjectLocation(uri);

  // Cloudflare rejects a signed link that was changed, so the server has to
  // sign the download itself.
  if (parsed != null && parsed.$3 == 'r2') {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'r2-files',
        body: {
          'action': 'read',
          'bucket': parsed.$1,
          'path': parsed.$2,
          'download': fileName,
        },
      );
      return (response.data as Map?)?['url'] as String? ?? signed;
    } catch (_) {
      return signed;
    }
  }

  // Supabase storage serves the file as a download when asked to.
  final target = Uri.parse(signed);
  return target.replace(queryParameters: {
    ...target.queryParameters,
    'download': fileName,
  }).toString();
}

/// Returns `(bucket, objectPath, accessKind)` or null if not a storage object URL.
(String, String, String)? parseSupabaseStorageObjectLocation(Uri uri) {
  final segments = uri.pathSegments;
  // Large files kept in Cloudflare R2: /functions/v1/r2-files/<bucket>/<path>
  final r2 = segments.indexOf('r2-files');
  if (r2 >= 0 && r2 + 2 < segments.length) {
    return (segments[r2 + 1], segments.sublist(r2 + 2).join('/'), 'r2');
  }
  final objectIdx = segments.indexOf('object');
  if (objectIdx < 0 || objectIdx + 2 >= segments.length) return null;

  final accessKind = segments[objectIdx + 1];
  if (!{'public', 'authenticated', 'sign'}.contains(accessKind)) {
    return null;
  }

  final bucket = segments[objectIdx + 2];
  if (objectIdx + 3 >= segments.length) return null;

  final objectPath = segments.sublist(objectIdx + 3).join('/');
  // pathSegments are already decoded.
  return (bucket, objectPath, accessKind);
}
