import 'package:center_for_biblical_studies/features/forum/room_members_dialog.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeService extends SupabaseService {
  _FakeService() : super.testable();

  final members = <({String userId, String name})>[
    (userId: 'owner', name: 'Owner'),
  ];

  @override
  Future<List<({String userId, String name})>> fetchRoomMembers(
    String roomId,
  ) async =>
      [...members];

  @override
  Future<bool> addRoomMember(String roomId, String email) async {
    if (email != 'anna@example.com') return false;
    members.add((userId: 'anna', name: 'Anna'));
    return true;
  }

  @override
  Future<void> removeRoomMember(String roomId, String userId) async {
    members.removeWhere((m) => m.userId == userId);
  }
}

void main() {
  testWidgets('adds and removes members; the owner cannot be removed',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RoomMembersDialog(
          roomId: 'room',
          ownerId: 'owner',
          apiService: _FakeService(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Owner'), findsOneWidget);
    expect(find.byIcon(Icons.person_remove_outlined), findsNothing);

    await tester.enterText(find.byType(TextField), 'nobody@example.com');
    await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
    await tester.pumpAndSettle();
    expect(find.text("Aucun compte n'utilise cet e-mail"), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'anna@example.com');
    await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Anna'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_remove_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Anna'), findsNothing);
  });
}
