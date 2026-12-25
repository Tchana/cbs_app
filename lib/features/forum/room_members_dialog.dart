import 'package:center_for_biblical_studies/data/group/group_data.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Opens the member list of a private room. Shown to the room's creator only.
class RoomMembersButton extends StatelessWidget {
  const RoomMembersButton({super.key, required this.group});

  final GroupData group;

  @override
  Widget build(BuildContext context) {
    final roomId = group.uuid;
    if (group.is_private != true || roomId == null) {
      return const SizedBox.shrink();
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || group.created_by != userId) {
      return const SizedBox.shrink();
    }

    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    return IconButton(
      icon: const Icon(Icons.group_add_outlined),
      tooltip: l10n.members,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => RoomMembersDialog(roomId: roomId, ownerId: userId),
      ),
    );
  }
}

class RoomMembersDialog extends StatefulWidget {
  const RoomMembersDialog({
    super.key,
    required this.roomId,
    required this.ownerId,
    this.apiService = const SupabaseService.testable(),
  });

  final String roomId;
  final String ownerId;
  final SupabaseService apiService;

  @override
  State<RoomMembersDialog> createState() => _RoomMembersDialogState();
}

class _RoomMembersDialogState extends State<RoomMembersDialog> {
  final _emailController = TextEditingController();
  List<({String userId, String name})> _members = const [];
  bool _busy = true;
  String? _error;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));

  @override
  void initState() {
    super.initState();
    _run(() async => null);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Runs [action], which returns an error message or null, then reloads the list.
  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      error = await action();
      final members = await widget.apiService.fetchRoomMembers(widget.roomId);
      if (mounted) _members = members;
    } catch (_) {
      if (mounted) error = _l10n.membersError;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  void _add() {
    final email = _emailController.text.trim();
    if (email.isEmpty || _busy) return;
    _run(() async {
      final found = await widget.apiService.addRoomMember(widget.roomId, email);
      if (!mounted) return null;
      if (!found) return _l10n.memberNotFound;
      _emailController.clear();
      return null;
    });
  }

  void _remove(String userId) {
    _run(() async {
      await widget.apiService.removeRoomMember(widget.roomId, userId);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    return AlertDialog(
      title: Text(l10n.members),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                labelText: l10n.memberEmail,
                errorText: _error,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  tooltip: l10n.addMember,
                  onPressed: _busy ? null : _add,
                ),
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final member in _members)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(member.name),
                      trailing: member.userId == widget.ownerId
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.person_remove_outlined),
                              tooltip: l10n.removeMember,
                              onPressed:
                                  _busy ? null : () => _remove(member.userId),
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}
