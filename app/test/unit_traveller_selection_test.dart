import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/services/traveller_selection.dart';

const a = LinkedTraveller(id: 'a', name: 'A');
const b = LinkedTraveller(id: 'b', name: 'B');

SessionState caretaker(String id) =>
    SessionState()
      ..signIn(SignedInAccount(id: id, role: UserRole.caretaker, name: ''));

void main() {
  final service = MockAccountLinkService.byCaretaker(const {
    'one': [a],
    'two': [a, b],
  });

  test('the mock links nobody by default', () async {
    expect(await MockAccountLinkService().linkedTravellers('one'), isEmpty);
  });

  test('a single linked traveller is chosen', () async {
    final session = caretaker('one');
    expect(await loadLinkedTravellers(session, service), [a]);
    expect(session.selectedTraveller, a);
  });

  test(
    'several travellers wait for a choice; a valid choice is kept',
    () async {
      final session = caretaker('two');
      await loadLinkedTravellers(session, service);
      expect(session.selectedTraveller, isNull);
      session.selectTraveller(b);
      await loadLinkedTravellers(session, service);
      expect(session.selectedTraveller, b);
    },
  );

  test('a choice that is no longer linked is dropped', () async {
    final session = caretaker('two')
      ..selectTraveller(const LinkedTraveller(id: 'x', name: 'X'));
    await loadLinkedTravellers(session, service);
    expect(session.selectedTraveller, isNull);
  });

  test('unknown caretakers and travellers get no list or choice', () async {
    final stranger = caretaker('nobody');
    expect(await loadLinkedTravellers(stranger, service), isEmpty);
    expect(stranger.selectedTraveller, isNull);

    final traveller = SessionState()
      ..signIn(
        const SignedInAccount(id: 'one', role: UserRole.traveller, name: ''),
      )
      ..selectTraveller(a);
    expect(await loadLinkedTravellers(traveller, service), isEmpty);
    expect(traveller.selectedTraveller, isNull);
  });

  test('signing out or in clears the choice', () {
    final session = caretaker('one')..selectTraveller(a);
    session.signOut();
    expect(session.selectedTraveller, isNull);
    session
      ..signIn(
        const SignedInAccount(id: 'two', role: UserRole.caretaker, name: ''),
      )
      ..selectTraveller(b)
      ..signIn(
        const SignedInAccount(id: 'one', role: UserRole.caretaker, name: ''),
      );
    expect(session.selectedTraveller, isNull);
  });
}
