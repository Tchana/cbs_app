import 'dart:convert';

import 'package:center_for_biblical_studies/services/auth_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Work started but not handed in, so that leaving the page loses nothing.
///
/// Chosen answers are saved on the device and survive a restart. Attached files
/// are too large for that: they are kept while the app stays open.
class AssignmentDrafts {
  AssignmentDrafts._();

  static final _files = <String, Map<String, PlatformFile?>>{};

  static String _key(String assignmentId) =>
      'assignment_draft.${AuthService.currentUser?.id}.$assignmentId';

  static Map<String, PlatformFile?> files(String assignmentId) =>
      _files.putIfAbsent(_key(assignmentId), () => {});

  static Future<Map<String, String>> choices(String assignmentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(assignmentId));
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveChoices(
    String assignmentId,
    Map<String, String?> selected,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(assignmentId),
      jsonEncode({
        for (final entry in selected.entries)
          if (entry.value != null) entry.key: entry.value,
      }),
    );
  }

  static Future<void> clear(String assignmentId) async {
    _files.remove(_key(assignmentId));
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(assignmentId));
  }
}
